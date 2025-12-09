# Homelab Documentation

Welcome to the Homelab documentation! This guide will walk you through setting up and managing your homelab infrastructure using Ansible.

## Table of Contents

1. [Introduction](introduction.md)
2. [Prerequisites](prerequisites.md)
   - [Ubuntu Setup](prerequisites.md#ubuntu-setup)
   - [Git Installation](prerequisites.md#git-installation)
   - [Ansible Installation](prerequisites.md#ansible-installation)
3. [Initial Setup](initial-setup.md)
   - [Repository Setup](initial-setup.md#repository-setup)
   - [SSH Key Setup](initial-setup.md#ssh-key-setup)
4. [Device Configuration](device-configuration.md)
   - [Raspberry Pi Setup](device-configuration.md#raspberry-pi-setup)
   - [Desktop Computer Setup](device-configuration.md#desktop-computer-setup)
5. [Ansible Basics](ansible-basics.md)
   - [Inventory Management](ansible-basics.md#inventory-management)
   - [Playbook Execution](ansible-basics.md#playbook-execution)
6. [Security](security.md)
   - [Ansible Vault](security.md#ansible-vault)
   - [SSH Security](security.md#ssh-security)
7. [Troubleshooting](troubleshooting.md)
   - [Common Issues](troubleshooting.md#common-issues)
   - [Debugging Tips](troubleshooting.md#debugging-tips)
8. [Backups](backup.md)

## Infrastructure Documentation

9. [Roles Overview](roles-overview.md)
   - [Infrastructure Roles](roles-overview.md#infrastructure-roles)
   - [Application Roles](roles-overview.md#application-roles)
   - [Monitoring & Logging Roles](roles-overview.md#monitoring--logging-roles)
10. [Playbooks Guide](playbooks-guide.md)
    - [Main Orchestration](playbooks-guide.md#main-orchestration-playbooks)
    - [Application Deployment](playbooks-guide.md#application-deployment-playbooks)
    - [Backup & Restore](playbooks-guide.md#backup--restore-playbooks)
11. [System Architecture](architecture.md)
    - [Service Architecture](architecture.md#service-architecture)
    - [Network Architecture](architecture.md#network-architecture)
    - [Security Architecture](architecture.md#security-architecture)
12. [Services Documentation](services.md)
    - [Document Management](services.md#document-management-services)
    - [Monitoring Services](services.md#monitoring-services)
    - [Infrastructure Services](services.md#infrastructure-services)
13. [Nginx Reverse Proxy](nginx-reverse-proxy.md)
    - [DNS Configuration](nginx-reverse-proxy.md#dns-configuration-opnsense)
    - [Service Mappings](nginx-reverse-proxy.md#service-mappings)
    - [Firewall Configuration](nginx-reverse-proxy.md#firewall-configuration)
14. [Git Setup](git-setup.md)
    - [Security Considerations](git-setup.md#security-considerations)
    - [Repository Setup](git-setup.md#git-repository-setup)
    - [Workflow Recommendations](git-setup.md#workflow-recommendations)

## Quick Start

If you're eager to get started, follow these basic steps:

1. Install Ubuntu on your management computer
2. Install Git and Ansible
3. Clone this repository
4. Set up SSH keys
5. Configure your inventory
6. Run the playbooks

For detailed instructions, please refer to the specific sections in this documentation. 