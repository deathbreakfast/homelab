---
name: homelab-devices
description: Inventory of Sean's homelab machines and the exact names to use for them (laptop, desktop (Ubuntu), desktop (Windows), server, rpi4b-01, ...). Use whenever you name a machine, say where a command runs, give an ssh command, or read a script or doc whose name mentions "laptop", "desktop", "this PC", "workstation" or "server".
---

# Homelab devices: what to call each machine

The user owns several machines and the word "laptop" gets overloaded: a script named
`laptop-setup` runs on other machines too, and older notes call the desktop "this PC".
Use the names in the **Say** column, and say where every command runs.

## The machines

| Say | Inventory / ssh name | Hardware | OS | Address | Login user | Role |
|---|---|---|---|---|---|---|
| **the laptop** | `sean-o-rourke-IdeaPad-Slim-3-15ITN9` (no ssh alias: you run here) | Lenovo IdeaPad Slim 3 15ITN9 | Ubuntu 26.04 | 192.168.1.210 (Wi-Fi) | `sean-o-rourke` | Ansible control node. Claude Code sessions in `~/homelab` run here. `make …` commands run here |
| **the desktop (Ubuntu)** | `desktop` (`ssh desktop`) | Alienware Aurora R12: i7-11700KF, 32 GB, RTX 2080 Ti | Ubuntu 26.04 on the 2 TB X16 NVMe | 192.168.1.41 (wired) | `seanorourke` | Workstation, and the swarm (tachyon) orchestrator until the server takes over |
| **the desktop (Windows)** | none (Ansible never manages it) | same PC as above | Windows on the 512 GB Micron 2300 NVMe | 192.168.1.41 when booted | — | Gaming and Windows-only apps. Shares D: (Toshiba 2 TB HDD) and K: (SanDisk 1 TB SSD) with Ubuntu at `/mnt/d` and `/mnt/k` |
| **the server** (or forge-01) | `forge-01` (not in the inventory yet) | EPYC build server | Ubuntu Server 26.04 (planned) | 192.168.1.60 (planned) | `seanorourke` | Build server, future swarm orchestrator and LAN build cache. Not online yet |
| **forge-02** | `forge-02` (only an example file so far) | 1-slot build server | planned | 192.168.1.61 (planned) | `seanorourke` | Extra swarm worker. Not built yet |
| **rpi4b-01** (or "the Pi") | `rpi4b-01` | Raspberry Pi 4 Model B | Raspberry Pi OS (Debian 12 bookworm) | 192.168.1.51 | `pi` (key `~/.ssh/homelab_key`) | Paperless-ngx, Math Helper, monitoring hub (Prometheus, Grafana, Loki, Alertmanager), the setup guide at http://192.168.1.51:8095/, the Harrowtide book at http://192.168.1.51:8096/ (also http://harrowtide.home.com/), uf-design mocks at http://192.168.1.51:8097/ (also http://mocks.home.com/) |
| **Home Assistant** | `homeassistant` (probe only) | appliance | Home Assistant OS | 192.168.1.50 | — | Home automation. Ansible never logs in; monitoring only pings it |
| **the firewall** (OPNsense) | none | i7-7700, 16 GB | OPNsense | 192.168.0.1 | — | Router, DHCP reservations, firewall |
| **the NAS** | none | i7-9900, 16 GB, 10× 3 TB HDD | FreeNAS/OpenNAS (planned) | — | — | Under construction. The build cache may move here later |

Gone or not part of the homelab:
- **houselights** (Raspberry Pi 3B, was 192.168.1.121) died on 2026-12-18. Its config is kept for a replacement; don't target it.
- **WSL** on the desktop (Windows) was wiped when the desktop moved to dual-boot Ubuntu. Its backup is in `K:\wsl-backup` (`/mnt/k/wsl-backup` from Ubuntu).
- **The cloud workstation** (`uf-ws-main`, an AWS instance that `laptop-setup` mentions) is not a homelab machine.

## Rules

1. **"The laptop" means only the IdeaPad.** Never call the desktop or the server "the laptop". "Laptop" is a nickname: its inventory name and hostname stay `sean-o-rourke-IdeaPad-Slim-3-15ITN9`. Don't rename them, because the base role sets each machine's hostname from its inventory name.
2. **The desktop is one PC with two operating systems, and only one runs at a time.** Always say which one: "the desktop (Ubuntu)" or "the desktop (Windows)". Shorten to "the desktop" only when the OS is obvious from context. While Windows is booted, `ssh desktop` doesn't answer.
3. **Say where every command runs.** Put it before the code block ("On the laptop:", "On the desktop (Ubuntu):"). Commands run on the laptop against another machine use ssh: `ssh -t desktop '…'`. If the user is sitting at that machine, they can drop the `ssh desktop` part. Say so if they seem unsure.
4. **Don't infer the machine from a script name.** `laptop-setup` (in the unified-field workspace) sets up *any* developer machine, including the desktop. "Workstation" in Ansible means the desktop; in `laptop-setup` it means the AWS cloud workstation.
5. **Follow the setup guide's labels.** `docs/setup/index.html` has Laptop, Desktop and Build server tabs, and each command block's `data-where` label says where it runs ("on the laptop", "on the desktop (Ubuntu)", "the desktop (Windows, admin PowerShell)"). Older notes, commits and chats say "this PC" for the desktop.
6. **Name drives by model and size, never by device name.** On the desktop (Ubuntu), `nvme0n1` and `nvme1n1` can swap between boots.

## Keeping this current

The Ansible inventory is the source of truth for hosts and addresses:
`ansible/inventory/hosts.yml` and `ansible/inventory/host_vars/<name>.yml`. When a machine
is added, renamed, retired or changes address there, update this table in the same commit.
