#!/usr/bin/env bash
# doctor.sh [control|build]: one line per check, "ok|warn|FAIL  check  detail". Run by ops/health.yml as the
# admin user. "control" (the laptop) skips the swarm, Docker and toolchain checks: it only runs Ansible.
kind=${1:-build}
uid=$(id -u); export XDG_RUNTIME_DIR=/run/user/$uid DOCKER_HOST=unix:///run/user/$uid/docker.sock
row() { printf '%-5s %-22s %s\n' "$1" "$2" "$3"; }
chk() { if eval "$2" >/dev/null 2>&1; then row ok "$1" "$3"; else row "${4:-FAIL}" "$1" "${5:-$3}"; fi; }

. /etc/os-release; sd=$(systemctl --version | awk 'NR==1{print $2}')
row ok os "$PRETTY_NAME, kernel $(uname -r), systemd $sd"
(( sd >= 256 )) && row ok systemd "$sd (credd needs 256+)" || row warn systemd "$sd: too old for tachyon-credd"
row ok hardware "$(nproc) threads, $(free -g | awk '/Mem:/{print $2}') GiB RAM, $(lscpu | sed -n 's/^Model name: *//p')"
if systemd-creds has-tpm2 >/dev/null 2>&1; then row ok tpm2 "present"; else row warn tpm2 "none: enable fTPM in BIOS"; fi
for m in / /srv/tachyon /srv/cache; do
  [ -d "$m" ] || continue
  a=$(df -BG --output=avail "$m" | tail -1 | tr -dc 0-9); t=ok
  [ "$m" = /srv/tachyon ] && (( a < 80 )) && t=warn; (( a < 20 )) && t=FAIL
  row $t "disk $m" "${a}G free ($(findmnt -no SOURCE --target "$m"))"
done
for d in /dev/nvme[0-9]; do
  [ -e "$d" ] || continue
  u=$(sudo -n nvme smart-log -o json "$d" 2>/dev/null | jq -r '.percent_used // .percentage_used // "?"')
  t=ok; [[ $u =~ ^[0-9]+$ ]] && (( u > 80 )) && t=warn
  row $t "nvme $(basename $d)" "${u}% endurance used"
done
if [ "$kind" = control ]; then
  chk "homelab checkout" "[ -x ~/homelab/.venv/bin/ansible-playbook ]" "~/homelab with its venv" FAIL "missing: make control-nodes"
  chk "ansible secrets" "[ -s ~/.vault_password.txt ] && [ -s ~/.ssh/homelab_key ]" "vault password and homelab_key" warn "missing: move the secrets over (Laptop tab, step 4)"
  [ -f /var/run/reboot-required ] && row warn reboot "required: make reboot HOST=$(hostname)"
  exit 0
fi
chk linger "[ -e /var/lib/systemd/linger/$(id -un) ]" "on" FAIL "off: sudo loginctl enable-linger $(id -un)"
chk docker "docker info" "$(docker info -f '{{.ServerVersion}} {{range .SecurityOptions}}{{.}} {{end}}' 2>/dev/null | grep -o '^[^ ]* \|rootless' | tr -d '\n')" FAIL "not answering on $DOCKER_HOST"
if docker inspect -f '{{json .NetworkSettings.Networks}}' uf-ci-postgres 2>/dev/null | grep -qx '{}'; then
  row FAIL postgres "uf-ci-postgres lost its network: make postgres ACTION=repair"
fi
chk "worker image" "docker image inspect tachyon-worker:latest" "$(docker image inspect -f '{{.Created}}' tachyon-worker:latest 2>/dev/null | cut -c1-16)" warn "missing (builds on first make site, or: systemctl --user start tachyon-worker-rebuild)"
n=$(docker ps -q --filter name=tachyon 2>/dev/null | wc -l); row ok "swarm containers" "$n running"
for u in tachyon-credd tachyon-swarm tachyon-worker-rebuild.timer docker-prune.timer; do
  if systemctl --user cat "$u" >/dev/null 2>&1; then
    s=$(systemctl --user is-active "$u" 2>/dev/null); e=$(systemctl --user is-enabled "$u" 2>/dev/null)
    t=ok; [ "$e" = enabled ] && [ "$s" != active ] && t=FAIL; row $t "unit $u" "$s, $e"
  fi
done
c=$(ls ~/.config/tachyon/credd/*.cred 2>/dev/null | wc -l); [ -d ~/.config/tachyon/credd ] && { t=ok; (( c < 7 )) && t=warn; row $t "sealed secrets" "$c of 7"; }
[ -d "${XDG_RUNTIME_DIR}/tachyon-credd" ] && row ok "credd sockets" "$(ls ${XDG_RUNTIME_DIR}/tachyon-credd | wc -l) sockets"
if systemctl --user is-active -q tachyon-swarm 2>/dev/null; then
  chk "swarm api" "curl -fsS -m 5 http://127.0.0.1:8737/api/state -o /dev/null" "answers on :8737" FAIL "service up, API not answering"
fi
chk "gh login" "gh auth status" "$(gh api user -q .login 2>/dev/null)" warn "not logged in: gh auth login"
if [ -r ~/.config/sccache/env ]; then
  . ~/.config/sccache/env
  if [ -n "${SCCACHE_ENDPOINT:-}" ]; then chk "build cache" "curl -s -m 5 -o /dev/null $SCCACHE_ENDPOINT" "$SCCACHE_ENDPOINT" FAIL "$SCCACHE_ENDPOINT unreachable"; fi
  command -v sccache >/dev/null && row ok sccache "$(sccache --show-stats 2>/dev/null | awk -F'  +' '/Cache hits rate/ && !/Rust|C\/C/{print "hit rate " $2; exit}')"
fi
for t in rustc cargo cargo-leptos sccache node claude gh; do
  p=$(PATH=$HOME/.cargo/bin:$HOME/.local/bin:$PATH command -v $t 2>/dev/null) || { [ -s ~/.nvm/nvm.sh ] && . ~/.nvm/nvm.sh >/dev/null && p=$(command -v $t 2>/dev/null); }
  [ -n "$p" ] && row ok "tool $t" "$($p --version 2>/dev/null | head -1)" || row warn "tool $t" "not installed"
done
for m in ~/.cache ~/unified-field/_wt-tachyon; do
  findmnt -rn --target "$m" -o TARGET | grep -qx "$m" && row ok "bind $m" "$(findmnt -no SOURCE --target "$m")" || { [ -d /srv/tachyon ] && row warn "bind $m" "on the boot drive"; }
done
[ -f /var/run/reboot-required ] && row warn reboot "required: make reboot HOST=$(hostname)"
true
