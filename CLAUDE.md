# Homelab

Ansible for Sean's homelab. The setup guide is `docs/setup/index.html`, served from rpi4b-01 at http://192.168.1.51:8095/.

## Machines: use these names

- **the laptop**: the Lenovo IdeaPad, Ubuntu. The Ansible control node, and where Claude Code runs in this repo. Only this machine is "the laptop".
- **the desktop (Ubuntu)** / **the desktop (Windows)**: one Alienware PC that dual-boots. Say which OS. `ssh desktop` reaches Ubuntu only.
- **the server**: forge-01, the EPYC build server. Not online yet.
- **rpi4b-01**: the Raspberry Pi 4B (Paperless, monitoring, the setup guide).

Say where every command runs ("On the laptop:", "On the desktop (Ubuntu):"). The full inventory, with addresses, users and naming rules, is in the `homelab-devices` skill (`.claude/skills/homelab-devices/SKILL.md`). Keep it in step with `ansible/inventory/`.
