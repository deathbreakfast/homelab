# Nginx Reverse Proxy Setup

This document describes the nginx reverse proxy configuration for routing all web services through subdomains.

## Overview

The nginx reverse proxy is deployed on `rpi4b-01` (192.168.1.51) and routes all web services through subdomains of `home.com` and `home.net`. All services are accessible via HTTP on port 80, with a custom 404 page for the default domains.

## DNS Configuration (OPNSense)

To enable the reverse proxy, you must configure DNS records in OPNSense to point all domains to the nginx server.

### Required DNS Records

Configure the following DNS records in OPNSense (Services → Unbound DNS → Overrides):

#### A Records

| Domain | Type | IP Address | Description |
|--------|------|------------|-------------|
| `home.com` | A | `192.168.1.51` | Base domain (shows 404 page) |
| `*.home.com` | A | `192.168.1.51` | Wildcard for all subdomains |
| `home.net` | A | `192.168.1.51` | Base domain (shows 404 page) |
| `*.home.net` | A | `192.168.1.51` | Wildcard for all subdomains |

### OPNSense Configuration Steps

1. **Access OPNSense Web Interface**
   - Navigate to `https://192.168.0.1` (or your OPNSense IP)
   - Login with your credentials

2. **Navigate to DNS Overrides**
   - Go to **Services → Unbound DNS → Overrides**
   - Click **Add** to create a new DNS override

3. **Create Base Domain Records**
   - **Domain**: `home.com`
   - **Type**: `A`
   - **IP Address**: `192.168.1.51`
   - **Description**: `Nginx Reverse Proxy - home.com`
   - Click **Save**

   - **Domain**: `home.net`
   - **Type**: `A`
   - **IP Address**: `192.168.1.51`
   - **Description**: `Nginx Reverse Proxy - home.net`
   - Click **Save**

4. **Create Wildcard Records**
   - **Domain**: `*.home.com`
   - **Type**: `A`
   - **IP Address**: `192.168.1.51`
   - **Description**: `Nginx Reverse Proxy - Wildcard home.com`
   - Click **Save**

   - **Domain**: `*.home.net`
   - **Type**: `A`
   - **IP Address**: `192.168.1.51`
   - **Description**: `Nginx Reverse Proxy - Wildcard home.net`
   - Click **Save**

5. **Apply Changes**
   - Click **Apply Changes** at the top of the page
   - Wait for the DNS service to reload

### Verify DNS Configuration

After configuring DNS, verify the records resolve correctly:

```bash
# Test base domain
nslookup home.com

# Test wildcard subdomain
nslookup ha.home.com
nslookup paperless.home.com

# Test from a client device
ping ha.home.com
```

## Service Mappings

The following services are configured in the reverse proxy:

| Subdomain | Backend | Port | Description |
|-----------|---------|------|-------------|
| `ha.home.com` / `ha.home.net` | `homeassistant` (192.168.1.50) | 8123 | Home Assistant |
| `paperless.home.com` / `paperless.home.net` | `rpi4b-01` (192.168.1.51) | 8000 | Paperless-ngx |
| `paperless-gpt.home.com` / `paperless-gpt.home.net` | `rpi4b-01` (192.168.1.51) | 8001 | Paperless-GPT |
| `houselights.home.com` / `houselights.home.net` | `houselights` (192.168.1.121) | 8070 | Houselights Controller |
| `math.home.com` / `math.home.net` | `rpi4b-01` (192.168.1.51) | 5003 | Math Helper Frontend |
| `prometheus.home.com` / `prometheus.home.net` | `rpi4b-01` (192.168.1.51) | 9090 | Prometheus |
| `grafana.home.com` / `grafana.home.net` | `rpi4b-01` (192.168.1.51) | 3000 | Grafana |
| `alertmanager.home.com` / `alertmanager.home.net` | `rpi4b-01` (192.168.1.51) | 9093 | Alertmanager |
| `loki.home.com` / `loki.home.net` | `rpi4b-01` (192.168.1.51) | 3100 | Loki |

## Firewall Configuration

Ensure OPNSense firewall allows traffic to the nginx server:

### Required Firewall Rules

1. **HTTP Traffic (Port 80)**
   - **Action**: Allow
   - **Interface**: LAN
   - **Protocol**: TCP
   - **Destination**: `192.168.1.51`
   - **Destination Port**: `80`
   - **Description**: `Nginx Reverse Proxy HTTP`

2. **HTTPS Traffic (Port 443)** - For future SSL/TLS
   - **Action**: Allow
   - **Interface**: LAN
   - **Protocol**: TCP
   - **Destination**: `192.168.1.51`
   - **Destination Port**: `443`
   - **Description**: `Nginx Reverse Proxy HTTPS`

### OPNSense Firewall Configuration Steps

1. Navigate to **Firewall → Rules → LAN**
2. Click **Add** to create a new rule
3. Configure the rule:
   - **Action**: `Pass`
   - **Interface**: `LAN`
   - **Protocol**: `TCP`
   - **Destination**: `Single host or alias` → `192.168.1.51`
   - **Destination Port**: `80` (or `443` for HTTPS)
   - **Description**: `Nginx Reverse Proxy HTTP`
4. Click **Save**
5. Click **Apply Changes**

## Deployment

### Deploy Nginx Reverse Proxy

To deploy the nginx reverse proxy on `rpi4b-01`:

```bash
# Deploy only nginx reverse proxy
ansible-playbook -i ansible/inventory/hosts ansible/playbooks/nginx-reverse-proxy.yml

# Or include in full site deployment
ansible-playbook -i ansible/inventory/hosts ansible/playbooks/site.yml
```

### Verify Deployment

After deployment, verify nginx is running:

```bash
# Check nginx status
ssh pi@rpi4b-01 "sudo systemctl status nginx"

# Test nginx configuration
ssh pi@rpi4b-01 "sudo nginx -t"

# Check nginx is listening on port 80
ssh pi@rpi4b-01 "sudo netstat -tlnp | grep :80"
```

### Test Services

Test each service through the reverse proxy:

```bash
# Test Home Assistant
curl -H "Host: ha.home.com" http://192.168.1.51

# Test Paperless
curl -H "Host: paperless.home.com" http://192.168.1.51

# Test default 404 page
curl http://home.com

# Test from browser
# Navigate to: http://ha.home.com
# Navigate to: http://paperless.home.com
# Navigate to: http://home.com (should show 404)
```

## Configuration Files

The nginx configuration is managed by Ansible and includes:

- **Main Config**: `/etc/nginx/nginx.conf`
- **Service Configs**: `/etc/nginx/sites-available/*.conf`
- **Enabled Sites**: `/etc/nginx/sites-enabled/*.conf`
- **404 Page**: `/usr/share/nginx/html/404.html`

### View Configuration

```bash
# View main nginx config
ssh pi@rpi4b-01 "sudo cat /etc/nginx/nginx.conf"

# List all service configs
ssh pi@rpi4b-01 "sudo ls -la /etc/nginx/sites-available/"

# View specific service config
ssh pi@rpi4b-01 "sudo cat /etc/nginx/sites-available/ha.conf"
```

## Logs

Nginx logs are located at:

- **Access Log**: `/var/log/nginx/access.log`
- **Error Log**: `/var/log/nginx/error.log`

### View Logs

```bash
# View access log
ssh pi@rpi4b-01 "sudo tail -f /var/log/nginx/access.log"

# View error log
ssh pi@rpi4b-01 "sudo tail -f /var/log/nginx/error.log"

# Search for specific domain
ssh pi@rpi4b-01 "sudo grep 'ha.home.com' /var/log/nginx/access.log"
```

## Troubleshooting

### Service Not Accessible

1. **Check DNS Resolution**
   ```bash
   nslookup ha.home.com
   # Should resolve to 192.168.1.51
   ```

2. **Check Nginx Status**
   ```bash
   ssh pi@rpi4b-01 "sudo systemctl status nginx"
   ```

3. **Check Nginx Configuration**
   ```bash
   ssh pi@rpi4b-01 "sudo nginx -t"
   ```

4. **Check Backend Service**
   ```bash
   # Test backend directly
   curl http://192.168.1.50:8123  # Home Assistant
   curl http://192.168.1.51:8000  # Paperless
   ```

5. **Check Nginx Logs**
   ```bash
   ssh pi@rpi4b-01 "sudo tail -50 /var/log/nginx/error.log"
   ```

### 404 Page Not Showing

1. **Check Default Server Block**
   ```bash
   ssh pi@rpi4b-01 "sudo cat /etc/nginx/sites-available/default.conf"
   ```

2. **Verify 404 HTML File**
   ```bash
   ssh pi@rpi4b-01 "sudo ls -la /usr/share/nginx/html/404.html"
   ```

### WebSocket Issues

Some services (Home Assistant, Houselights) require WebSocket support. The configuration includes WebSocket proxy settings for these services. If you experience issues:

1. Check the service config includes WebSocket location blocks
2. Verify proxy headers are set correctly
3. Check backend service WebSocket configuration

## Future Enhancements

- **SSL/TLS Support**: Add Let's Encrypt certificates for HTTPS
- **Rate Limiting**: Implement rate limiting per service
- **Authentication**: Add basic auth or OAuth for sensitive services
- **Monitoring**: Add nginx metrics to Prometheus
- **Load Balancing**: Configure multiple backend servers if needed

## Related Documentation

- [Services Documentation](services.md) - Details about all services
- [Architecture Documentation](architecture.md) - Network architecture
- [Security Documentation](security.md) - Security best practices













