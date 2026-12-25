# Homelab operations. Every target runs Ansible from ./.venv (make setup creates it).
# Walkthrough with copy-paste commands: docs/setup/index.html
#
#   make setup                         control node: venv, collections, local file checks
#   make bootstrap HOST=forge-01       first contact with a fresh Ubuntu install (asks the password once)
#   make check LIMIT=forge-01          dry run with diffs, changes nothing
#   make site [LIMIT=forge-01]         apply everything (Pis, build servers, workstations)
#   make control-nodes / build-servers / workstations / pis   (LIMIT=host, TAGS=claude,... to run some roles)
#   make build-servers-early LIMIT=forge-01,monitoring_hub   everything except data drives, Docker, cache, swarm
#   make storage HOST=forge-01 FORMAT=1    format BLANK data drives (refuses any drive with data)
#   make setup-guide                   publish docs/setup to rpi4b-01 (http://192.168.1.51:8095/)
#   make harrowtide                    build origin/main of harrowtide (not ~/harrowtide), publish to rpi4b-01 (http://harrowtide.home.com/)
#   make health [LIMIT=...]            doctor table per machine
#   make facts  [LIMIT=...]            hardware report + supported build slots -> docs/hosts/
#   make update [LIMIT=...] [NOREBOOT=1]   apt upgrades, drain + reboot when needed
#   make reboot HOST=... [FORCE=1]     drain swarm jobs, reboot, doctor
#   make cleanup [LIMIT=...] [DAYS=3] [DEEP=1]   free disk (targets, docker, logs)
#   make repo-sync [LIMIT=...]         fast-forward clean checkouts, fetch swarm mirrors
#   make toolchain [LIMIT=...]         re-pin Rust/cargo tools/Node/claude, rebuild worker image
#   make swarm ACTION=status|start|stop|restart|logs|update [REF=...]
#   make cache [RESET=1]               build-cache size and sccache hit rates
#   make postgres ACTION=up|repair|down [LIMIT=...]
#   make backup-swarm                  nightly swarm.db backup to the rclone remote
#   make power HOST=... ACTION=status|on|off|soft|wake
#   make bench HOST=forge-01 BLOCK=H0|H1|H2|H3|all|fetch
#   make lint                          ansible-lint + syntax check of every playbook
#   make graph                         show the inventory

SHELL := /bin/bash
export PYTHONWARNINGS := ignore
export ANSIBLE_CONFIG := $(CURDIR)/ansible/ansible.cfg
VENV := $(CURDIR)/.venv/bin
PB := cd ansible && $(VENV)/ansible-playbook
lim = $(if $(LIMIT),--limit $(LIMIT),)$(if $(TAGS), --tags $(TAGS),)
need_host = $(if $(HOST),,$(error HOST=<name from ansible/inventory/hosts.yml> is required))

.PHONY: setup-guide harrowtide mocks setup bootstrap check site control-nodes build-servers build-servers-early workstations pis storage health facts update reboot \
        cleanup repo-sync toolchain swarm cache postgres backup-swarm power bench lint graph

setup:
	./scripts/setup-control-node.sh

bootstrap:
	$(need_host)
	$(PB) playbooks/bootstrap.yml -e target=$(HOST) --ask-pass --ask-become-pass

check:
	$(PB) playbooks/site.yml --check --diff $(lim)

site:
	$(PB) playbooks/site.yml $(lim)

setup-guide:
	$(PB) playbooks/pis.yml --tags setup_guide

harrowtide:
	$(PB) playbooks/harrowtide.yml $(lim)

mocks:
	$(PB) playbooks/uf-mocks.yml $(lim)

control-nodes:
	$(PB) playbooks/control-nodes.yml $(lim)

build-servers:
	$(PB) playbooks/build-servers.yml $(lim)

# For a server whose data drives aren't in yet: skips storage, Docker, the
# build cache, the swarm and bench, which all write to /srv on those drives.
build-servers-early:
	$(PB) playbooks/build-servers.yml $(lim) --tags base,ssh,users,devtools,firewall,monitoring,hub

workstations:
	$(PB) playbooks/workstations.yml $(lim)

pis:
	$(PB) playbooks/pis.yml $(lim)

storage:
	$(need_host)
	$(PB) playbooks/build-servers.yml --limit $(HOST) --tags storage $(if $(FORMAT),-e storage_allow_format=true,)

health:
	$(PB) playbooks/ops/health.yml $(lim)

facts:
	$(PB) playbooks/ops/facts.yml $(lim)

update:
	$(PB) playbooks/ops/update.yml $(lim) $(if $(NOREBOOT),-e noreboot=true,)

reboot:
	$(need_host)
	$(PB) playbooks/ops/reboot.yml -e target=$(HOST) $(if $(FORCE),-e force=true,)

cleanup:
	$(PB) playbooks/ops/disk-cleanup.yml $(lim) $(if $(DAYS),-e cleanup_days=$(DAYS),) $(if $(DEEP),-e cleanup_deep=true,)

repo-sync:
	$(PB) playbooks/ops/repo-sync.yml $(lim)

toolchain:
	$(PB) playbooks/ops/toolchain-refresh.yml $(lim)

swarm:
	$(PB) playbooks/ops/swarm.yml -e action=$(or $(ACTION),status) $(if $(REF),-e ref=$(REF),)

cache:
	$(PB) playbooks/ops/cache.yml $(if $(RESET),-e reset=true,)

postgres:
	$(PB) playbooks/ops/postgres.yml $(lim) -e action=$(or $(ACTION),up)

backup-swarm:
	$(PB) playbooks/ops/backup-swarm.yml

power:
	$(need_host)
	$(PB) playbooks/ops/power.yml -e target=$(HOST) -e action=$(or $(ACTION),status)

bench:
	$(need_host)
	$(PB) playbooks/ops/bench.yml -e target=$(HOST) -e block_name=$(or $(BLOCK),H0)

lint:
	cd ansible && for p in playbooks/*.yml playbooks/ops/*.yml; do $(VENV)/ansible-playbook --syntax-check $$p >/dev/null || exit 1; done && echo "syntax ok"
	cd ansible && $(VENV)/ansible-lint playbooks/site.yml playbooks/bootstrap.yml playbooks/build-servers.yml playbooks/workstations.yml playbooks/ops/

graph:
	cd ansible && $(VENV)/ansible-inventory --graph
