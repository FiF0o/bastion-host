# Ollama AWS Infrastructure

This Terraform configuration deploys Ollama with Llama 3.2 8B model on AWS EC2 spot instances for cost-effective LLM hosting.

## Prerequisites

1. **AWS CLI configured** with appropriate credentials and permissions
2. **Terraform installed** (version >= 1.0)
3. **AWS Key Pair** created in eu-west-1 region
4. **Your laptop's public IP address** (get from https://whatismyipaddress.com/)

## Quick Start

1. **Clone and navigate to terraform directory**
   ```bash
   cd terraform
   ```

2. **Create terraform.tfvars file**
   ```bash
   cp terraform.tfvars.example terraform.tfvars
   # Edit terraform.tfvars with your actual values
   ```

3. **Initialize Terraform**
   ```bash
   terraform init
   ```

4. **Validate configuration**
   ```bash
   terraform validate
   terraform fmt
   ```

5. **Plan deployment**
   ```bash
   terraform plan
   ```

6. **Deploy infrastructure**
   ```bash
   terraform apply
   ```

7. **Connect to your instance**
   ```bash
   # Use the SSH command from terraform output
   terraform output ssh_command
   ```

## Configuration Variables

| Variable | Description | Default | Required |
|----------|-------------|---------|----------|
| `laptop_ip` | Your laptop IP in CIDR format | - | Yes |
| `key_pair_name` | AWS key pair name | - | Yes |
| `instance_type` | EC2 instance type | `g5.xlarge` | No |
| `availability_zone` | AWS AZ in eu-west-1 | `eu-west-1a` | No |
| `region` | AWS region | `eu-west-1` | No |
| `root_volume_size` | EBS volume size (GB) | `50` | No |

## Cost Estimates (Spot Pricing)

- **g5.xlarge**: ~$7.20/day (GPU-accelerated, recommended)
- **c5.4xlarge**: ~$4.80/day (CPU-only alternative)
- **m5.2xlarge**: ~$2.64/day (Balanced, lighter workloads)

## Outputs

After deployment, Terraform provides:
- Instance private IP address
- SSH connection command
- Ollama API URL
- Cost estimates
- Connection instructions

## Cleanup

To destroy all resources:
```bash
terraform destroy
```

## Troubleshooting

- **Service not ready**: Wait 5-10 minutes for Ollama setup to complete
- **SSH connection issues**: Verify your IP address and key pair
- **Spot interruption**: Instance will automatically restart with launch template

## Next Steps

After deployment, the infrastructure will be ready for implementing the remaining tasks:
- Data sources for existing AWS infrastructure
- Security group configuration
- User data script for Ollama setup
- Launch template and spot instance configuration