#!/bin/bash
set -euxo pipefail

# Cloud-init script for Tailscale installation and configuration
# Variables: ${name}, ${tailscale_auth_key}, ${tailscale_args}

# Update system packages
export DEBIAN_FRONTEND=noninteractive
apt-get update
# apt-get upgrade -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold"

# Install CloudWatch agent
wget https://s3.amazonaws.com/amazoncloudwatch-agent/ubuntu/arm64/latest/amazon-cloudwatch-agent.deb
dpkg -i -E ./amazon-cloudwatch-agent.deb
rm amazon-cloudwatch-agent.deb

# Configure CloudWatch Logs agent (file-based collection)
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'CWAGENT'
{
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/cloud-init-output.log",
            "log_group_name": "/tailscale/${name}/cloud-init",
            "log_stream_name": "{instance_id}",
            "timezone": "UTC"
          },
          {
            "file_path": "/var/log/tailscale/tailscaled.log",
            "log_group_name": "/tailscale/${name}/daemon",
            "log_stream_name": "{instance_id}",
            "timezone": "UTC"
          }
        ]
      }
    }
  }
}
CWAGENT

# Start CloudWatch agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# Install Tailscale using official install script
curl -fsSL https://tailscale.com/install.sh | sh

# Create log directory for Tailscale
mkdir -p /var/log/tailscale

# Create systemd override to redirect tailscaled logs to file
mkdir -p /etc/systemd/system/tailscaled.service.d
cat > /etc/systemd/system/tailscaled.service.d/override.conf <<'OVERRIDE'
[Service]
StandardOutput=append:/var/log/tailscale/tailscaled.log
StandardError=append:/var/log/tailscale/tailscaled.log
OVERRIDE

# Create systemd service to logout from Tailscale on shutdown
# This removes the device from the Tailnet when the instance is terminated
cat > /etc/systemd/system/tailscale-logout.service <<'LOGOUT'
[Unit]
Description=Logout from Tailscale on shutdown
DefaultDependencies=no
Before=shutdown.target reboot.target halt.target
Requires=tailscaled.service
After=tailscaled.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/true
ExecStop=/usr/bin/tailscale logout

[Install]
WantedBy=multi-user.target
LOGOUT

# Reload systemd and restart tailscaled to pick up logging changes
systemctl daemon-reload
systemctl restart tailscaled
systemctl enable --now tailscale-logout.service

# Enable IP forwarding (required for subnet routing, harmless for other roles)
echo 'net.ipv4.ip_forward = 1' | tee -a /etc/sysctl.conf
echo 'net.ipv6.conf.all.forwarding = 1' | tee -a /etc/sysctl.conf
sysctl -p

# Join Tailnet with auth key and additional arguments
tailscale up --auth-key="${tailscale_auth_key}" ${tailscale_args}

# Log successful join
echo "Tailscale successfully joined the Tailnet with name: ${name}"
