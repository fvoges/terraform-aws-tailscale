#!/bin/bash
set -euxo pipefail

# Log all output for debugging
exec > >(tee /var/log/user-data.log) 2>&1
echo "Starting demo-target setup at $(date)"

# Update package lists
export DEBIAN_FRONTEND=noninteractive
apt-get update

# Install nginx
apt-get install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" nginx

# Get instance details for the HTML page
PRIVATE_IP=$(hostname -I | awk '{print $1}')
GENERATED_DATE=$(date)

# Create a demo page that displays instance metadata
cat > /var/www/html/index.html <<HTMLEOF
<!DOCTYPE html>
<html>
<head>
    <title>Tailscale Subnet Router Demo</title>
    <style>
        body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
            max-width: 800px;
            margin: 50px auto;
            padding: 20px;
            background: #f5f5f5;
        }
        .container {
            background: white;
            padding: 30px;
            border-radius: 8px;
            box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        }
        h1 { color: #4F46E5; }
        .success { color: #059669; font-weight: bold; font-size: 1.2em; }
        .info { background: #EEF2FF; padding: 15px; border-radius: 4px; margin: 20px 0; }
        code { background: #E5E7EB; padding: 2px 6px; border-radius: 3px; color: #1F2937; }
        pre {
            background: #1F2937;
            padding: 15px;
            border-radius: 4px;
            overflow-x: auto;
        }
        pre code {
            background: transparent;
            color: #F9FAFB;
            padding: 0;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Tailscale Subnet Router Demo</h1>
        <p class="success">SUCCESS! You reached this instance via the subnet router.</p>

        <div class="info">
            <h3>What This Proves:</h3>
            <ul>
                <li>This instance has <strong>NO Tailscale agent</strong> installed</li>
                <li>This instance has <strong>NO public HTTP access</strong></li>
                <li>You can only reach this page through the <strong>Tailscale subnet router</strong></li>
                <li>Traffic flow: Your Device &rarr; Tailscale Mesh &rarr; Subnet Router &rarr; This Instance</li>
            </ul>
        </div>

        <h3>Instance Details:</h3>
        <p>Name: <code>${name}</code></p>
        <p>Private IP: <code>$PRIVATE_IP</code></p>
        <p>Generated: <code>$GENERATED_DATE</code></p>

        <h3>Verification Commands:</h3>
        <pre><code># From your Tailscale-connected device:
curl http://$PRIVATE_IP

# Check Tailscale status to see the subnet route:
tailscale status

# Ping test:
ping $PRIVATE_IP</code></pre>
    </div>
</body>
</html>
HTMLEOF

# Ensure nginx is running and enabled
systemctl enable nginx
systemctl restart nginx

echo "Demo target setup complete at $(date)"
echo "Access the demo page at: http://$PRIVATE_IP"
