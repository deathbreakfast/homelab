#!/usr/bin/env bash
# setup-control-node.sh: make this machine an Ansible control node for the homelab.
#
# Creates ./.venv with pinned ansible-core + ansible-lint, installs the collections in
# ansible/requirements.yml, and checks the local-only files Ansible needs (vault password,
# vault files, SSH key). Safe to rerun. Works on Ubuntu 24.04/26.04 and WSL.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$PWD
VENV=$ROOT/.venv

say() { printf '\033[1m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[33m!!  %s\033[0m\n' "$*"; }

if ! python3 -c 'import venv, ensurepip' 2>/dev/null; then
  say "installing python3-venv (sudo)"
  sudo apt-get update -qq && sudo apt-get install -y -qq python3-venv python3-pip
fi
command -v sshpass >/dev/null || { say "installing sshpass (needed once, for bootstrap) (sudo)"; sudo apt-get install -y -qq sshpass; }

[[ -x $VENV/bin/python ]] || { say "creating $VENV"; python3 -m venv "$VENV"; }
"$VENV/bin/pip" install -q --upgrade pip
"$VENV/bin/pip" install -q -r requirements.txt
say "ansible: $("$VENV/bin/ansible" --version | head -1)"

say "installing collections"
"$VENV/bin/ansible-galaxy" collection install -r ansible/requirements.yml -p ansible/collections >/dev/null

say "checking local-only files (never committed)"
ok=1
[[ -f $HOME/.vault_password.txt ]] || { warn "missing ~/.vault_password.txt (restore it from your backup, or create one: see docs/setup/index.html step 4)"; ok=0; }
for v in ansible/inventory/group_vars/all/vault.yml ansible/inventory/group_vars/raspberry_pis/vault.yml; do
  [[ -f $v ]] || { warn "missing $v (restore from backup, or: make vault-init)"; ok=0; }
done
[[ -f $HOME/.ssh/homelab_key ]] || { warn "missing ~/.ssh/homelab_key (restore it, or: ssh-keygen -t ed25519 -f ~/.ssh/homelab_key -C homelab)"; ok=0; }

cat <<MSG

Done. Activate with:  source $VENV/bin/activate
(or just use the Makefile targets; they use .venv automatically)
MSG
((ok)) || exit 3
