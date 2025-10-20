# Design Document

## Overview

This design implements a cost-effective AWS infrastructure for running Ollama with Llama 3.2 8B model using spot instances. The architecture prioritizes simplicity, cost optimization, and automated recovery while providing secure access for IDE integration testing.

## Architecture

### High-Level Architecture

```mermaid
graph TB
    Dev[Developer Laptop] -->|SSH Port 22| SG[Security Group]
    SG --> EC2[EC2 Spot Instance<br/>g5.xlarge]
    EC2 --> Ollama[Ollama Service<br/>Port 11434]
    Ollama --> Model[Llama 3.2 8B Model]
    
    LT[Launch Template] -->|Auto Recovery| EC2
    UD[User Data Script] -->|Setup| Ollama
    
    subgraph AWS VPC
        SG
        EC2
    end
```

### Network Architecture

- **Single AZ Deployment**: eu-west-1a (or configurable within eu-west-1)
- **VPC**: Default VPC with existing private subnet
- **Security Group**: Restrictive inbound rules (SSH from laptop IP only)
- **IP Addressing**: Private IP only, no Elastic IP (cost optimization)
- **Internet Access**: Outbound only via NAT Gateway for initial setup, then restricted

## Components and Interfaces

### 1. EC2 Instance Configuration

**Instance Specifications:**
- **Type**: g5.xlarge (primary recommendation)
  - 4 vCPUs, 16GB RAM, 1 NVIDIA A10G GPU
  - Optimal for Llama 3.2 8B inference with GPU acceleration
  - Cost: ~$0.30/hour spot (~$7.20/day) in eu-west-1
- **AMI**: Amazon Linux 2023 (with NVIDIA drivers pre-installed)
- **Storage**: 50GB gp3 EBS volume (sufficient for OS + model)
- **Network**: Private subnet, no public IP, access via private IP only
- **Spot Configuration**: Persistent spot request with launch template

### 2. Security Group Rules

```hcl
# Inbound Rules
SSH (22)     -> Source: [LAPTOP_IP]/32
Ollama (11434) -> Source: [LAPTOP_IP]/32  # Direct API access from laptop

# Outbound Rules
HTTPS (443)  -> Destination: 0.0.0.0/0  # Only for initial model download
HTTP (80)    -> Destination: 0.0.0.0/0  # Only for initial setup
# Note: Outbound internet access will be restricted after initial setup
```

### 3. Launch Template Configuration

**Key Components:**
- Instance type and AMI specification
- Security group association
- Key pair for SSH access
- User data script for automated setup
- Spot instance configuration

### 4. User Data Script Architecture

**Setup Sequence:**
1. System updates and NVIDIA GPU driver verification
2. Native Ollama installation (direct binary, no Docker)
3. Ollama configuration for increased token limits and GPU utilization
4. Llama 3.2 8B model download and GPU optimization
5. Service startup with GPU acceleration enabled
6. Network security lockdown (restrict outbound internet after setup)
7. Logging configuration for troubleshooting

**Ollama Configuration:**
- **Context Length**: Increased to 8192 tokens (from default 2048)
- **GPU Layers**: Full GPU utilization for Llama 3.2 8B
- **Memory Management**: Optimized for g5.xlarge GPU memory
- **API Settings**: Bind to all interfaces for laptop access

## Data Models

### Terraform Variables

```hcl
variable "laptop_ip" {
  description = "Developer laptop IP address for SSH access"
  type        = string
}

variable "key_pair_name" {
  description = "AWS key pair name for SSH access"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "g5.xlarge"
}

variable "availability_zone" {
  description = "AWS availability zone"
  type        = string
  default     = "eu-west-1a"
}

variable "region" {
  description = "AWS region"
  type        = string
  default     = "eu-west-1"
}
```

### Outputs

```hcl
output "instance_private_ip" {
  description = "Private IP address of the EC2 instance"
  value       = aws_instance.ollama_instance.private_ip
}

output "ssh_command" {
  description = "SSH command to connect to the instance via private IP"
  value       = "ssh -i ~/.ssh/${var.key_pair_name}.pem ec2-user@${aws_instance.ollama_instance.private_ip}"
}

output "ollama_api_url" {
  description = "Ollama API endpoint URL (private IP)"
  value       = "http://${aws_instance.ollama_instance.private_ip}:11434"
}
```

## Error Handling

### Spot Instance Interruption

**Detection and Recovery:**
1. AWS automatically terminates spot instance when capacity needed
2. Launch template triggers replacement instance request
3. User data script re-executes full setup process
4. Service becomes available within 5-10 minutes

**Monitoring and Alerts:**
- CloudWatch logs for user data script execution
- Instance status checks for health monitoring
- Manual verification via SSH and API health checks

### Installation Failures

**Common Failure Points:**
1. **Native Ollama installation failure**: Retry mechanism in user data script
2. **Model download timeout**: Increased timeout values and retry logic
3. **GPU driver issues**: Verify NVIDIA drivers and CUDA compatibility
4. **Network connectivity**: Proper error logging and diagnostic commands
5. **Configuration errors**: Validate Ollama config file syntax and permissions

**Recovery Strategies:**
- Comprehensive logging in `/var/log/ollama-setup.log`
- Idempotent setup scripts (can be re-run safely)
- Manual recovery procedures documented in outputs

## Testing Strategy

### Infrastructure Testing

**Terraform Validation:**
1. `terraform validate` - syntax and configuration validation
2. `terraform plan` - resource planning verification
3. `terraform apply` - actual deployment testing
4. Resource verification via AWS CLI/Console

### Service Testing

**Ollama Service Verification:**
1. **SSH Connectivity**: Verify SSH access from laptop IP
2. **Service Status**: Check Ollama service running status
3. **API Health**: Test API endpoint response
4. **Model Loading**: Verify Llama 3.2 8B model availability
5. **Inference Test**: Simple prompt/response test

**Test Commands:**
```bash
# SSH connection test
ssh -i ~/.ssh/key.pem ec2-user@[INSTANCE_IP]

# Service status check
sudo systemctl status ollama

# API health check
curl http://localhost:11434/api/tags

# Simple inference test
curl -X POST http://localhost:11434/api/generate \
  -H "Content-Type: application/json" \
  -d '{"model": "llama3.2:8b", "prompt": "Hello, how are you?"}'
```

### Spot Instance Recovery Testing

**Interruption Simulation:**
1. Manual spot instance termination via AWS Console
2. Monitor launch template triggering replacement
3. Verify automated setup completion
4. Test service availability post-recovery

## Security Considerations

### Access Control

- **SSH Key Management**: Use existing or generate new key pair
- **IP Restriction**: Security group limited to laptop IP only
- **No Password Authentication**: Key-based SSH access only
- **Minimal Attack Surface**: Only SSH port exposed

### Data Protection

- **No Persistent Data**: Stateless service, no sensitive data storage
- **Temporary Storage**: Models downloaded fresh on each instance
- **Network Security**: Private subnet option for enhanced security (future enhancement)

### Cost Controls

- **Spot Instance Limits**: Natural cost ceiling via spot pricing
- **Resource Monitoring**: CloudWatch for usage tracking
- **Automatic Termination**: Consider scheduled shutdown for cost control

## Implementation Notes

### Native vs Docker Installation

**Chosen Approach: Native Installation**
- Direct GPU access without Docker overhead
- Better performance for GPU-accelerated inference
- Simpler configuration for GPU drivers and CUDA
- Lower memory footprint and faster startup
- Direct control over Ollama configuration files

### Ollama Configuration Details

**Configuration File Location**: `/etc/ollama/ollama.conf`
```bash
# Increase context length for longer prompts
OLLAMA_NUM_CTX=8192
# Enable GPU acceleration
OLLAMA_GPU_LAYERS=33  # Full GPU utilization for Llama 3.2 8B
# Bind to all interfaces for remote access
OLLAMA_HOST=0.0.0.0:11434
# Optimize memory usage
OLLAMA_MAX_LOADED_MODELS=1
```

### Network Security Implementation

**Cost-Optimized Security:**
- **Default VPC**: Use existing infrastructure (no additional VPC costs)
- **Private IP Only**: No Elastic IP charges (~$3.65/month savings)
- **Restricted Internet**: Outbound access only during initial setup
- **Laptop-Only Access**: Security group restricts all access to laptop IP

### Alternative Instance Types

**Fallback Options:**
- **c5.4xlarge**: CPU-only alternative (~$4.80/day spot)
- **m5.2xlarge**: Balanced option for lighter workloads (~$2.64/day spot)
- **g4dn.xlarge**: Older GPU option if g5 unavailable

### Future Enhancements

**Potential Improvements:**
1. **Load Balancer**: For multiple instance deployment
2. **Auto Scaling**: Dynamic scaling based on usage
3. **Persistent Storage**: EFS for model caching across instances
4. **Monitoring**: Enhanced CloudWatch metrics and alarms
5. **Private Networking**: VPN or private subnet deployment