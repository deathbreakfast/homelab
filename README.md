# Homelab Infrastructure

This repository contains the Ansible playbooks and configuration for managing my homelab infrastructure, including Raspberry Pis and other computers. The project includes automated deployment of Paperless-ngx for document management with encrypted cloud backups.

## Project Structure

```
.
├── ansible/                  # Ansible configuration and playbooks
│   ├── group_vars/          # Group variables
│   ├── host_vars/           # Host-specific variables
│   ├── inventory/           # Inventory files
│   ├── roles/              # Ansible roles
│   └── playbooks/          # Ansible playbooks
├── docs/                    # Additional documentation
├── .gitignore              # Git ignore file
└── README.md               # This file
```

## Network Layout

```mermaid
graph TD
    subgraph "Internet"
        A[Comcast ISP<br/>Internet Provider]
    end
    
    subgraph "Edge"
        B[Nighthawk CM300<br/>DOCSIS 3.1<br/>2.5 Gbps Modem]
    end
    
    subgraph "Core Network"
        C[OPNSense Firewall<br/>i7-7700 • 16GB RAM<br/>192.168.0.1]
        D[Unifi US-48-500W<br/>48-Port Managed Switch<br/>PoE+ Capable]
    end
    
    subgraph "Wireless Infrastructure"
        E[NetGear WAX610<br/>WiFi 6 AX1800<br/>Access Point #1]
        F[NetGear WAX610<br/>WiFi 6 AX1800<br/>Access Point #2]
        G[NetGear WAX610<br/>WiFi 6 AX1800<br/>Access Point #3]
    end
    
    subgraph "Mini Rack"
        I[TP-Link TL-SG105<br/>5-Port Gigabit Switch<br/>Unmanaged]
        H[Raspberry Pi 4B<br/>rpi4b-01<br/>192.168.0.45<br/>Paperless-ngx]
        HL[Raspberry Pi 3B<br/>houselights<br/>192.168.1.121<br/>Holiday Lights Controller]
        J[Raspberry Pi 4B<br/>homeassistant<br/>192.168.0.43<br/>Home Assistant OS]
    end
    
    subgraph "Storage"
        K[NAS Server<br/>i7-9900 • 16GB RAM<br/>10x 3TB HDD<br/>FreeNAS/OpenNAS<br/>Under Construction]
    end
    
    subgraph "Gaming Infrastructure"
        L[3 Desktop Gaming Computers<br/>Wired Connection]
    end
    
    A -.->|Internet| B
    B -->|WAN Port| C
    C -->|LAN Port| D
    D -->|PoE+ Port| E
    D -->|PoE+ Port| F
    D -->|PoE+ Port| G
    D -->|Ethernet Port| I
    D -->|Ethernet Port| K
    D -->|Ethernet Port| L
    I -->|Ethernet Port| H
    I -->|Ethernet Port| HL
    I -->|Ethernet Port| J
    
    style A fill:#1565c0,color:#ffffff,stroke:#0d47a1,stroke-width:2px
    style B fill:#7b1fa2,color:#ffffff,stroke:#4a148c,stroke-width:2px
    style C fill:#388e3c,color:#ffffff,stroke:#1b5e20,stroke-width:2px
    style D fill:#f57c00,color:#ffffff,stroke:#e65100,stroke-width:2px
    style E fill:#c2185b,color:#ffffff,stroke:#880e4f,stroke-width:2px
    style F fill:#c2185b,color:#ffffff,stroke:#880e4f,stroke-width:2px
    style G fill:#c2185b,color:#ffffff,stroke:#880e4f,stroke-width:2px
    style I fill:#795548,color:#ffffff,stroke:#3e2723,stroke-width:2px
    style H fill:#00695c,color:#ffffff,stroke:#004d40,stroke-width:2px
    style HL fill:#ff6f00,color:#ffffff,stroke:#e65100,stroke-width:2px
    style J fill:#4caf50,color:#ffffff,stroke:#2e7d32,stroke-width:2px
    style K fill:#ff9800,color:#ffffff,stroke:#e65100,stroke-width:2px
    style L fill:#673ab7,color:#ffffff,stroke:#4527a0,stroke-width:2px
```

### WiFi/IoT Devices

```mermaid
graph TD
    subgraph "WiFi Infrastructure"
        WIFI[WiFi Access Points<br/>3x NetGear WAX610]
    end
    
    subgraph "Mobile Devices"
        M1[4 Cell Phones • 2 Tablets]
    end
    
    subgraph "Entertainment"
        GC[Gaming Consoles<br/>PS3 • PS4 • PS5<br/>XBox 360 • XBox One<br/>4 Nintendo Switches]
        TV[6 Smart TVs]
        GP[2 WiFi Gaming Desktops]
    end
    
    subgraph "Smart Home"
        S1[Smart Door Nob • Smart Microwave<br/>Smart Dishwasher • WiFi Power Monitor]
        S2[8 Temperature Sensors • 3 Motion Sensors]
        S3[~30 Smart Bulbs]
    end
    
    WIFI -.->|WiFi| M1
    WIFI -.->|WiFi| GC
    WIFI -.->|WiFi| TV
    WIFI -.->|WiFi| GP
    WIFI -.->|WiFi| S1
    WIFI -.->|WiFi| S2
    WIFI -.->|WiFi| S3
    
    style WIFI fill:#c2185b,color:#ffffff,stroke:#880e4f,stroke-width:2px
    style M1 fill:#3f51b5,color:#ffffff,stroke:#283593,stroke-width:2px
    style GC fill:#e91e63,color:#ffffff,stroke:#ad1457,stroke-width:2px
    style TV fill:#ff5722,color:#ffffff,stroke:#d84315,stroke-width:2px
    style GP fill:#795548,color:#ffffff,stroke:#3e2723,stroke-width:2px
    style S1 fill:#9c27b0,color:#ffffff,stroke:#6a1b9a,stroke-width:2px
    style S2 fill:#9c27b0,color:#ffffff,stroke:#6a1b9a,stroke-width:2px
    style S3 fill:#9c27b0,color:#ffffff,stroke:#6a1b9a,stroke-width:2px
```

### Network Components

- **Internet Provider**: Comcast
- **Modem**: Nighthawk CM300 DOCSIS 3.1 (2.5 Gbps)
- **Firewall**: OPNSense running on i7-7700 with 16GB RAM
- **Core Switch**: Unifi US-48-500W (48-port managed switch)
- **WiFi Access Points**: 3x NetGear WAX610 WiFi 6 AX1800
- **Mini Rack Switch**: TP-Link TL-SG105 (5-port gigabit unmanaged switch)
- **Services**: 
  - Raspberry Pi 4B running Paperless-ngx (192.168.0.45)
  - Raspberry Pi 3B running Houselights controller (192.168.1.121)
  - Raspberry Pi 4B running Home Assistant OS (192.168.0.43)
  - NAS Server (i7-9900, 16GB RAM, 10x 3TB HDD, FreeNAS/OpenNAS) - Under Construction
  - 3 Desktop Gaming Computers (Wired)
- **WiFi/IoT Devices**:
  - **Mobile**: 4 Cell Phones, 2 Tablets
  - **Gaming Consoles**: PS3, PS4, PS5, XBox 360, XBox One, 4 Nintendo Switches
  - **Gaming PCs**: 2 WiFi Gaming Desktops
  - **Smart Home**: Smart Door Nob, Smart Microwave, Smart Dishwasher, WiFi Power Monitor
  - **Sensors**: 8 Temperature Sensors, 3 Motion Sensors
  - **Lighting**: ~30 Smart Bulbs
  - **Entertainment**: 6 Smart TVs

### Custom Services
- `rpi4b-01`: Paperless-ngx document management stack
- `houselights`: Holiday lighting controller from [`deathbreakfast/house-lights`](https://github.com/deathbreakfast/house-lights)

## Documentation

For detailed setup and usage instructions, please refer to the [documentation](docs/README.md). The documentation includes:

- Step-by-step setup guides
- Device configuration instructions
- Security best practices
- Troubleshooting guides

## Security

- **Never commit sensitive data** to this repository
- Use Ansible Vault for encrypting sensitive information
- Store secrets in a separate secure location
- Use environment variables for sensitive data when possible

## Requirements

- A Linux control node (the dual-boot desktop, or any Ubuntu box) with Python 3.10+
- `~/.vault_password.txt` and `~/.ssh/homelab_key` copied over from the old control node
- SSH access to managed nodes

`scripts/setup-control-node.sh` builds `.venv/` with a pinned ansible-core and installs the
collections into `ansible/collections/`. Run it once per control node.

## Getting Started

```bash
./scripts/setup-control-node.sh
make graph      # show the inventory groups
make health     # read-only check of every managed host
```

The comment block at the top of the `Makefile` lists every target. Most take `LIMIT=<host or group>`.

| Playbook | What it covers |
|---|---|
| `playbooks/site.yml` | Everything: imports `pis.yml`, `control-nodes.yml`, `build-servers.yml`, `workstations.yml` |
| `playbooks/control-nodes.yml` | The Ubuntu laptop that runs Ansible: base setup, monitoring, the homelab checkout and its venv |
| `playbooks/pis.yml` | The Raspberry Pis, each role sent only to its group (paperless only to `paperless_hosts`, the monitoring stack only to `monitoring_hub`) |
| `playbooks/build-servers.yml` | Ubuntu 26.04 build servers: base, storage, rootless Docker, dev tools, build cache, Tachyon swarm host, monitoring, bench |
| `playbooks/workstations.yml` | The dual-boot Linux desktop: the same dev tools plus Playwright; it runs the swarm until the build server does |
| `playbooks/bootstrap.yml` | First contact with a freshly installed host (password login, run once) |
| `playbooks/ops/*.yml` | Day-to-day jobs: health, update, reboot, disk-cleanup, repo-sync, toolchain, swarm, cache, postgres, backup-swarm, facts, power, bench |

## Build servers

Setting up the laptop, the dual-boot desktop and the build server is a step-by-step page with a tab per machine and copy buttons. It's served with shared progress (fields and checkmarks the same on every device) at http://192.168.1.51:8095/ on rpi4b-01; after editing it, `make setup-guide` publishes the new version. Opened from disk it keeps progress in the browser:
open [`docs/setup/index.html`](docs/setup/index.html) in a browser and type the server's IP at
the top. Every command on the page fills itself in.

A second server is one new file: copy `ansible/inventory/host_vars/forge-02.yml.example` to
`forge-02.yml`, set its IP, slot count and data drives, add it to `build_servers` in
`inventory/hosts.yml`, then run `make bootstrap HOST=forge-02` and
`make build-servers LIMIT=forge-02,monitoring_hub`.

The benchmark plan and the AWS numbers it compares against are in
[`docs/benchmarks/home-build-node.md`](docs/benchmarks/home-build-node.md). `make facts`
writes a hardware page per host to `docs/hosts/`.

Lint and a container test:

```bash
make lint
./ansible/tests/run-container-test.sh   # base, users and devtools on 26.04 and 24.04, run twice
```

## Inventory

The inventory is organized by device type and location. See `ansible/inventory/` for details.

### Current Devices
- **rpi4b-01** (192.168.0.45) - Raspberry Pi 4B running Paperless-ngx
- **houselights** (192.168.1.121) - Raspberry Pi 3B planned for holiday RGB lighting control

### Houselights Controller
The controller pulls code from [`deathbreakfast/house-lights`](https://github.com/deathbreakfast/house-lights) and runs it as a managed Flask service on the `houselights` Pi.

- Deploy / ensure service is running:
  ```bash
  ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/houselights.yml
  ```
- Pull latest code and restart gracefully:
  ```bash
  ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/houselights-update.yml
  ```

#### v2 Studio UI build requirements

Upstream `house-lights` now ships the experimental Studio UI at `/v2`, implemented as a React + Tailwind bundle under `src/static/v2`. Those static assets (for example `v2/dist/main.css`) are **not** committed and must be rebuilt after each upstream update. The houselights Ansible role now:

- Installs Node.js/npm alongside the Python toolchain
- Runs `scripts/build_v2.sh` whenever new code is pulled (or when `houselights_force_v2_build` is set)
- Restarts the service so `/v2` immediately serves the fresh bundle

If you are testing directly on the Pi, you can rebuild manually:

```bash
cd /opt/houselights/app
bash scripts/build_v2.sh
sudo systemctl restart houselights
```

Controllers default to `IS_CONTROLLER=true` now. Set `houselights_is_controller: false` (and `houselights_controller_host`) in host vars if you plan to deploy follower/renderer nodes so they skip the UI/database layer.

## Paperless-ngx

This project includes automated deployment of Paperless-ngx, a document management system that helps you go paperless. The deployment includes:

- Docker-based installation with PostgreSQL database
- Redis for task queue management
- OCR capabilities for document text extraction
- Web interface accessible at `http://192.168.0.45:8000`

### Deploying Paperless-ngx

To deploy Paperless-ngx on your Raspberry Pi:

```bash
ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/paperless.yml
```

Or include it in the main deployment:

```bash
ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/site.yml
```

## Backup System

The project includes an automated backup system for Paperless-ngx with:

- **Encrypted cloud storage** using rclone crypt
- **Automated daily backups** with cron scheduling
- **Automatic retention management** - keeps only 3 most recent backups
- **Backup verification** and integrity checks
- **Restore functionality** with safety measures
- **Multiple cloud providers** supported

### Deploying Backup System

```bash
ansible-playbook -i ansible/inventory/hosts.yml ansible/playbooks/backup.yml
```

**Important**: Configure your cloud storage credentials and encryption passwords in `ansible/group_vars/raspberry_pis.yml` before deployment.

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - See LICENSE file for details 