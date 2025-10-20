#!/bin/bash

# Ollama Setup Script for EC2 Instance
set -e

LOG_FILE="/var/log/ollama-setup.log"
exec > >(tee -a $LOG_FILE)
exec 2>&1

log_msg() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1"
}

log_msg "=== Ollama Setup Started ==="

# Get instance metadata
INSTANCE_ID=$(curl -s http://169.254.169.254/latest/meta-data/instance-id)
REGION=$(curl -s http://169.254.169.254/latest/meta-data/placement/region)

log_msg "Instance ID: $INSTANCE_ID"
log_msg "Region: $REGION"

# Update system
log_msg "Updating system packages..."
dnf update -y

# Install dependencies (with conflict resolution)
log_msg "Installing dependencies..."
dnf install -y --allowerasing curl wget htop git jq bc awscli || {
    log_msg "Dependency installation had issues, trying individual packages..."
    dnf install -y wget htop git jq bc awscli || true
}

# Install Ollama
log_msg "Installing Ollama..."
curl -fsSL https://ollama.com/install.sh | sh

# Verify Ollama installation
if ! command -v ollama &>/dev/null; then
    log_msg "ERROR: Ollama installation failed"
    exit 1
fi

# Create ollama user if it doesn't exist
if ! id "ollama" &>/dev/null; then
    useradd -r -s /bin/false -d /usr/share/ollama ollama
fi

# Create directories
mkdir -p /etc/ollama /var/lib/ollama
chown ollama:ollama /var/lib/ollama

# Create Ollama configuration
cat > /etc/ollama/ollama.conf << 'EOF'
OLLAMA_HOST=0.0.0.0:11434
OLLAMA_MODELS=/var/lib/ollama/models
OLLAMA_NUM_CTX=8192
OLLAMA_MAX_LOADED_MODELS=1
EOF

# Create systemd service
cat > /etc/systemd/system/ollama.service << 'EOF'
[Unit]
Description=Ollama Service
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/ollama serve
User=ollama
Group=ollama
Restart=always
RestartSec=3
EnvironmentFile=/etc/ollama/ollama.conf
StandardOutput=journal
StandardError=journal

[Install]
WantedBy=default.target
EOF

# Start Ollama service
log_msg "Starting Ollama service..."
systemctl daemon-reload
systemctl enable ollama
systemctl start ollama

# Wait for service to start
log_msg "Waiting for Ollama service..."
for i in {1..60}; do
    if systemctl is-active --quiet ollama; then
        break
    fi
    sleep 1
done

if ! systemctl is-active --quiet ollama; then
    log_msg "ERROR: Ollama service failed to start"
    systemctl status ollama --no-pager
    exit 1
fi

# Wait for API to be ready
log_msg "Waiting for Ollama API..."
for i in {1..120}; do
    if curl -f http://localhost:11434/api/tags >/dev/null 2>&1; then
        break
    fi
    sleep 1
done

if ! curl -f http://localhost:11434/api/tags >/dev/null 2>&1; then
    log_msg "ERROR: Ollama API not responding"
    exit 1
fi

# Download the specified model
log_msg "Downloading ${ollama_model} model (this may take several minutes)..."
if ! timeout 1800 env HOME=/root ollama pull ${ollama_model}; then
    log_msg "ERROR: Model download failed"
    exit 1
fi

# Verify model is available
if ! env HOME=/root ollama list | grep -q "${ollama_model}"; then
    log_msg "ERROR: Model not found after download"
    exit 1
fi

# Test inference
log_msg "Testing Ollama inference..."
TEST_RESULT=$(curl -s -X POST http://localhost:11434/api/generate \
    -H "Content-Type: application/json" \
    -d '{"model": "${ollama_model}", "prompt": "Hello", "stream": false}' \
    --max-time 60)

if ! echo "$TEST_RESULT" | jq -e '.response' >/dev/null 2>&1; then
    log_msg "ERROR: Inference test failed"
    exit 1
fi

# Create health check script
cat > /usr/local/bin/ollama-health-check.sh << 'EOF'
#!/bin/bash
echo "=== Ollama Health Check ==="
echo "Service: $(systemctl is-active ollama)"
echo "API: $(curl -f http://localhost:11434/api/tags >/dev/null 2>&1 && echo "OK" || echo "FAIL")"
echo "Model: $(env HOME=/root ollama list | grep -q "${ollama_model}" && echo "OK" || echo "FAIL")"
EOF
chmod +x /usr/local/bin/ollama-health-check.sh

# Performance optimizations
echo 'vm.swappiness=10' >> /etc/sysctl.conf
sysctl -p || true

# Final validation
log_msg "Final validation..."
if ! systemctl is-active --quiet ollama; then
    log_msg "ERROR: Service not active"
    exit 1
fi

if ! curl -f http://localhost:11434/api/tags >/dev/null 2>&1; then
    log_msg "ERROR: API not responding"
    exit 1
fi

if ! env HOME=/root ollama list | grep -q "${ollama_model}"; then
    log_msg "ERROR: Model not available"
    exit 1
fi

# Success
echo "SETUP_COMPLETED" > /var/log/ollama-setup-status
echo "Completion Time: $(date)" >> /var/log/ollama-setup-status
echo "Model: ${ollama_model}" >> /var/log/ollama-setup-status

INSTANCE_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)
log_msg "=== Setup Complete ==="
log_msg "API Endpoint: http://$INSTANCE_IP:11434"
log_msg "Health Check: /usr/local/bin/ollama-health-check.sh"
log_msg "Service Status: $(systemctl is-active ollama)"
log_msg "Model Available: ${ollama_model}"

# Run health check
/usr/local/bin/ollama-health-check.sh

log_msg "=== Ollama Setup Completed Successfully ==="