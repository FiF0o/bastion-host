# 🚀 Ollama AWS Infrastructure

Automated deployment of Ollama LLM server on AWS with Terraform.

## 📋 Prerequisites

### 1. Create AWS Key Pair

**Option A: Generate Locally (Recommended)**

You will need your .env file if you chose this option. Please see 2.Create your env file section.

```bash
# Generate SSH key pair
ssh-keygen -t rsa -b 4096 -f ./terraform/ollama-key -N ''

# Upload public key to AWS
aws ec2 import-key-pair \
  --key-name ollama-key \
  --public-key-material fileb://./terraform/ollama-key.pub \
  --region eu-west-1

# Verify upload
aws ec2 describe-key-pairs --key-names ollama-key --region eu-west-1

# Set correct permissions
chmod 600 ./terraform/ollama-key
```

**Option B: Create in AWS Console**
1. Go to **AWS Console** → **EC2** → **Key Pairs**
2. Click **"Create key pair"**
3. Name: `ollama-key`
4. Type: **RSA**
5. Format: **.pem**
6. Download the key file to the `terraform/` directory
7. Set permissions: `chmod 600 ./terraform/ollama-key`

### 2. Create .env File
Create a `.env` file in the `terraform/` directory with your AWS credentials and laptop IP:

```bash
# AWS Credentials
export AWS_ACCESS_KEY_ID=your_access_key_here
export AWS_SECRET_ACCESS_KEY=your_secret_key_here
export AWS_DEFAULT_REGION=eu-west-1
export AWS_ACCOUNT_ID=your_account_id_here

# Security Configuration (replace with your actual IP)
export TF_VAR_laptop_ip=YOUR_PUBLIC_IP/32
```

**Get your public IP:**
```bash
curl ifconfig.me
```

**Example .env file:**
```bash
export AWS_ACCESS_KEY_ID=AKIA...
export AWS_SECRET_ACCESS_KEY=wJalrXUt...
export AWS_DEFAULT_REGION=eu-west-1
export AWS_ACCOUNT_ID=123456789012
export TF_VAR_laptop_ip=203.0.113.1/32
```

### 3. Security Note
The `terraform.tfvars` file should **NOT** contain your laptop IP address. We use the `TF_VAR_laptop_ip` environment variable instead to prevent committing personal IP addresses (PII) to version control.

## ⚙️ Configuration

### Instance & Model Selection

Edit `terraform.tfvars` to configure your deployment:

```bash
# EC2 instance type - choose based on model requirements
instance_type = "t3.medium"    # 4GB RAM - good for 1B-3B models
# instance_type = "t3.large"   # 8GB RAM - good for 7B models  
# instance_type = "m5.xlarge"  # 16GB RAM - good for 13B+ models

# Ollama model to deploy
ollama_model = "llama3.2:3b"   # Default: small, fast model
# ollama_model = "llama3.1:8b" # Larger, more capable model
# ollama_model = "mistral:7b"  # Alternative 7B model
```

## 📊 Configuration Options

### Instance Types & Model Compatibility

| Instance Type | RAM | vCPUs | Cost/month | Recommended Models |
|---------------|-----|-------|------------|-------------------|
| t3.medium | 4GB | 2 | ~$30 | llama3.2:1b, llama3.2:3b, phi3:3.8b |
| t3.large | 8GB | 2 | ~$60 | llama3.1:8b, mistral:7b, qwen2.5:7b |
| m5.xlarge | 16GB | 4 | ~$140 | codellama:13b, qwen2.5:14b, gemma2:9b |
| m5.2xlarge | 32GB | 8 | ~$280 | llama3.1:70b, qwen2.5:32b |
| g4dn.xlarge | 16GB + GPU | 4 | ~$380 | Any model with GPU acceleration |

### Supported Models

| Model | Size | RAM Required | Use Case |
|-------|------|--------------|----------|
| llama3.2:1b | ~1GB | 2GB+ | Lightweight chat, basic tasks |
| llama3.2:3b | ~2GB | 4GB+ | General purpose, coding help |
| llama3.1:8b | ~4.7GB | 8GB+ | Advanced reasoning, complex tasks |
| mistral:7b | ~4.1GB | 8GB+ | Instruction following, analysis |
| codellama:13b | ~7.3GB | 16GB+ | Code generation, debugging |
| llama3.1:70b | ~40GB | 64GB+ | Research, advanced reasoning |

### Model & Instance Compatibility

**⚠️ Important**: Ensure your instance has sufficient RAM for your chosen model:

- **1B-3B models** (llama3.2:1b, llama3.2:3b): t3.medium (4GB RAM) ✅
- **7B-8B models** (llama3.1:8b, mistral:7b): t3.large (8GB RAM) ✅  
- **13B+ models** (codellama:13b): m5.xlarge (16GB RAM) ✅
- **70B+ models** (llama3.1:70b): m5.2xlarge (32GB+ RAM) ✅

**Deployment will fail if the model is too large for the instance!**

## 🚀 Deployment

```bash
# Navigate to terraform directory
cd terraform/

# Load AWS credentials
source .env

# Initialize Terraform
terraform init

# Deploy infrastructure (takes ~15 minutes)
terraform apply -auto-approve

# Get connection details
terraform output
```

## 🔗 Connecting to Ollama Server

### Method 1: SSH via Bastion Host (Recommended)

```bash
# Direct connection (from terraform output)
ssh -i ./ollama-key -J ec2-user@BASTION_PUBLIC_IP ec2-user@OLLAMA_PRIVATE_IP

# Example:
ssh -i ./ollama-key -J ec2-user@3.253.156.0 ec2-user@172.31.6.95
```

### Method 2: AWS Session Manager

```bash
# Load credentials
source .env

# Connect directly to Ollama instance
aws ssm start-session --target INSTANCE_ID

# Example:
aws ssm start-session --target i-07adb08ac3819b6c3
```

## 🧪 Testing Ollama API

### On the EC2 Instance

```bash
# Check service status
sudo systemctl status ollama

# List available models
ollama list

# Test API
curl http://localhost:11434/api/tags

# Test inference
curl -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "prompt": "Hello! Tell me a joke.", "stream": false}'
```

### From Your Laptop (SSH Tunnel Setup)

**Important**: You need TWO terminals for this setup!

#### Step 1: Terminal 1 - Create SSH Tunnel (Keep Open)

```bash
# Navigate to terraform directory
cd /path/to/your/terraform/directory

# Check if port 11434 is available on your laptop
lsof -i :11434

# If port 11434 is in use, use an alternative port (e.g., 11435)
# Set up SSH tunnel (replace IPs with your actual values from terraform output)
ssh -i ./ollama-key -L 11435:OLLAMA_PRIVATE_IP:11434 -J ec2-user@BASTION_PUBLIC_IP ec2-user@OLLAMA_PRIVATE_IP

# Example command:
ssh -i ./ollama-key -L 11435:172.31.6.95:11434 -J ec2-user@3.253.156.0 ec2-user@172.31.6.95
```

**Keep this terminal open!** It maintains the tunnel connection.

#### Step 2: Terminal 2 - Use the API

Open a **NEW terminal window** and test the API:

```bash
# Test API connection (use the port you set in the tunnel)
curl http://localhost:11435/api/tags

# Test inference
curl -X POST http://localhost:11435/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "prompt": "Hello from my laptop! Tell me a joke about AI.", "stream": false}'

# Pretty print JSON response (optional)
curl -s http://localhost:11435/api/tags | jq
```

#### Expected Response Example:

```json
{
  "model": "llama3.2:3b",
  "response": "Hello from the digital realm!\n\nWhy did the AI program go to therapy?\n\nBecause it was struggling with its \"logic\" and needed to process its emotions!\n\nHope that one \"byte\"-sized its way into your heart!",
  "done": true,
  "total_duration": 37296536640,
  "eval_count": 46
}
```

#### Troubleshooting Port Forwarding:

```bash
# Check what's using port 11434
lsof -i :11434

# Try alternative ports if needed
ssh -i ./ollama-key -L 8080:172.31.6.95:11434 -J ec2-user@3.253.156.0 ec2-user@172.31.6.95
ssh -i ./ollama-key -L 9090:172.31.6.95:11434 -J ec2-user@3.253.156.0 ec2-user@172.31.6.95

# Then update your curl commands to use the new port
curl http://localhost:8080/api/tags
```

#### Quick API Reference:

```bash
# List models
curl http://localhost:11435/api/tags

# Generate text (streaming)
curl -X POST http://localhost:11435/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "prompt": "Your prompt here", "stream": true}'

# Generate text (non-streaming)
curl -X POST http://localhost:11435/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "prompt": "Your prompt here", "stream": false}'

# Chat completion
curl -X POST http://localhost:11435/api/chat \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "messages": [{"role": "user", "content": "Hello!"}]}'
```

## � Using in Your Applications

### Python Example

```python
import requests
import json

# Make sure SSH tunnel is running in another terminal!
OLLAMA_URL = "http://localhost:11435"

def chat_with_ollama(prompt):
    response = requests.post(
        f"{OLLAMA_URL}/api/generate",
        headers={"Content-Type": "application/json"},
        json={
            "model": "llama3.2:3b",
            "prompt": prompt,
            "stream": False
        }
    )
    return response.json()["response"]

# Example usage
result = chat_with_ollama("Explain quantum computing in simple terms")
print(result)
```

### JavaScript/Node.js Example

```javascript
const axios = require('axios');

const OLLAMA_URL = 'http://localhost:11435';

async function chatWithOllama(prompt) {
    const response = await axios.post(`${OLLAMA_URL}/api/generate`, {
        model: 'llama3.2:3b',
        prompt: prompt,
        stream: false
    });
    return response.data.response;
}

// Example usage
chatWithOllama('Write a short poem about coding')
    .then(response => console.log(response))
    .catch(error => console.error('Error:', error));
```

### Important Notes for Development:

1. **Keep SSH Tunnel Running**: The tunnel must be active in a separate terminal
2. **Use Correct Port**: Match the port in your application code to your tunnel port
3. **Error Handling**: Always handle network errors and timeouts
4. **Rate Limiting**: Be mindful of inference time (~30-60 seconds per request)

## �📊 Instance Details

- **Instance Type**: t3.medium (4GB RAM, 2 vCPUs)
- **Model**: Llama 3.2 3B (~2GB)
- **OS**: Amazon Linux 2023
- **Cost**: ~$30/month
- **Setup Time**: ~15 minutes (fully automated)

## 🛠 What Gets Installed Automatically

1. ✅ **System Updates** and dependencies
2. ✅ **Ollama** (latest version)
3. ✅ **Llama 3.2 3B** model download
4. ✅ **Systemd service** configuration
5. ✅ **API endpoint** on port 11434
6. ✅ **Health check scripts**

## 🏗️ Architecture Extension Options

The current setup uses **SSH tunneling through a bastion host** for secure access. Here are alternative architectures for different use cases:

### Current Architecture
```
Laptop → SSH Tunnel → Bastion Host (Public) → Ollama Instance (Private)
```
- ✅ **Highly Secure**: Ollama not publicly exposed
- ❌ **Complex Setup**: Requires SSH tunnel management
- ❌ **Single User**: Not ideal for teams

### Option 1: Application Load Balancer + IP Restriction
```
Internet → ALB (HTTPS) → Ollama Instance (Private Subnet) ← NAT Gateway → Internet
```

**Benefits:**
- ✅ **No SSH Tunnels**: Direct HTTPS API access
- ✅ **SSL/TLS**: Automatic certificate management
- ✅ **IP Whitelisting**: Restrict to your IP only
- ✅ **Health Checks**: Automatic failover
- ✅ **Scalable**: Easy to add more instances

**Security:**
```hcl
# ALB Security Group - Only your IP
ingress {
  from_port   = 443
  to_port     = 443  
  protocol    = "tcp"
  cidr_blocks = ["YOUR_IP/32"]
}
```

**Usage:**
```bash
# Simple API calls - no tunnels needed!
curl https://ollama.yourdomain.com/api/tags
curl -X POST https://ollama.yourdomain.com/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:3b", "prompt": "Hello!"}'
```

**Cost Impact:** +$20-25/month (ALB + NAT Gateway)

### Option 2: API Gateway + Authentication
```
Internet → API Gateway → Lambda Authorizer → Ollama Instance (Private)
```

**Benefits:**
- ✅ **API Keys**: Secure access with tokens
- ✅ **Rate Limiting**: Control usage per key
- ✅ **Analytics**: Built-in monitoring
- ✅ **Team Access**: Multiple users with different keys

**Usage:**
```bash
curl -H "x-api-key: your-secret-key" \
     https://api.yourdomain.com/generate \
     -d '{"model": "llama3.2:3b", "prompt": "Hello!"}'
```

**Cost Impact:** +$10-15/month (API Gateway usage-based)

### Option 3: VPN Access
```
Laptop → WireGuard VPN → Private Network → Ollama Instance (Private)
```

**Benefits:**
- ✅ **Network Level**: Access to entire private network
- ✅ **Multiple Services**: Not just Ollama
- ✅ **Team Friendly**: VPN profiles for team members
- ✅ **No Public Exposure**: Everything remains private

**Cost Impact:** +$5-10/month (Small VPN instance)

### Option 4: CloudFlare Tunnel (Zero Trust)
```
Internet → CloudFlare → Tunnel → Ollama Instance (No Public IP)
```

**Benefits:**
- ✅ **Zero Inbound Ports**: No firewall rules needed
- ✅ **DDoS Protection**: CloudFlare's network
- ✅ **Access Policies**: Conditional access rules
- ✅ **Global CDN**: Improved performance

**Cost Impact:** $0-5/month (CloudFlare tunnel)

### Recommendation by Use Case:

| Use Case | Best Option | Why |
|----------|-------------|-----|
| **Personal Development** | ALB + IP Restriction | Simple, secure, no tunnels |
| **Small Team (2-5 people)** | API Gateway + Keys | Per-user access control |
| **Multiple Services** | VPN Access | Network-level access |
| **Public API (controlled)** | API Gateway + Auth | Professional API management |
| **Maximum Security** | Current SSH Tunnel | No public exposure at all |

### Implementation Notes:

- **Domain Required**: Most options need a custom domain (Route53 ~$12/year)
- **SSL Certificates**: Use AWS Certificate Manager (free)
- **Monitoring**: CloudWatch logs included in all options
- **Backup Strategy**: Consider cross-AZ deployments for production

Want to implement any of these architectures? The ALB option provides the best balance of simplicity and security for most users.

## 🧹 Cleanup

```bash
# Destroy all resources
source .env
terraform destroy -auto-approve
```

## 🔍 Troubleshooting

### Check Setup Status
```bash
# Setup completion status
cat /var/log/ollama-setup-status

# Setup logs
sudo cat /var/log/ollama-setup.log

# Service logs
sudo journalctl -u ollama -f

# Run health check
/usr/local/bin/ollama-health-check.sh
```

### Common Issues

1. **SSH Connection Fails**: Check key permissions (`chmod 600 ollama-key`)
2. **Model Not Loading**: Check RAM usage (`free -h`) - upgrade to larger instance if needed
3. **API Not Responding**: Check service status (`sudo systemctl status ollama`)

## 📝 Configuration Files

- `terraform.tfvars` - Your environment configuration
- `.env` - AWS credentials (create manually)
- `user_data.sh` - Automated setup script
- `variables.tf` - Terraform variables
- `outputs.tf` - Connection details