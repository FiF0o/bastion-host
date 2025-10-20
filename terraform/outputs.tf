# Terraform Outputs
# These outputs will be uncommented and implemented as resources are created in subsequent tasks

# Instance information outputs (Task 6)
output "instance_private_ip" {
  description = "Private IP address of the EC2 instance"
  value       = aws_instance.ollama_instance.private_ip
}

output "instance_id" {
  description = "EC2 instance ID"
  value       = aws_instance.ollama_instance.id
}

# Connection outputs (Task 7)
output "ssh_command" {
  description = "SSH command to connect to the instance with private key"
  value       = "ssh -i ~/.ssh/${var.key_pair_name}.pem ec2-user@${aws_instance.ollama_instance.private_ip}"
}

output "ssh_command_with_key_path" {
  description = "SSH command with explicit key path for connection"
  value       = "ssh -i ./ollama-key ec2-user@${aws_instance.ollama_instance.private_ip}"
}

output "session_manager_command" {
  description = "AWS Session Manager command to connect to the instance"
  value       = "aws ssm start-session --target ${aws_instance.ollama_instance.id}"
}

# Bastion Host Outputs
output "bastion_public_ip" {
  description = "Public IP address of the bastion host"
  value       = aws_instance.bastion_host.public_ip
}

output "bastion_ssh_command" {
  description = "SSH command to connect to bastion host"
  value       = "ssh -i ./ollama-key ec2-user@${aws_instance.bastion_host.public_ip}"
}

output "ssh_via_bastion_command" {
  description = "SSH command to connect to Ollama instance via bastion (jump host)"
  value       = "ssh -i ./ollama-key -J ec2-user@${aws_instance.bastion_host.public_ip} ec2-user@${aws_instance.ollama_instance.private_ip}"
}

output "ollama_api_url" {
  description = "Ollama API endpoint URL using private IP"
  value       = "http://${aws_instance.ollama_instance.private_ip}:11434"
}

output "ollama_health_check_url" {
  description = "Ollama API health check endpoint"
  value       = "http://${aws_instance.ollama_instance.private_ip}:11434/api/tags"
}

output "quick_connection_summary" {
  description = "Quick reference for connection details"
  value = {
    private_ip           = aws_instance.ollama_instance.private_ip
    bastion_public_ip    = aws_instance.bastion_host.public_ip
    ssh_via_bastion      = "ssh -i ./ollama-key -J ec2-user@${aws_instance.bastion_host.public_ip} ec2-user@${aws_instance.ollama_instance.private_ip}"
    session_manager      = "aws ssm start-session --target ${aws_instance.ollama_instance.id}"
    api_url              = "http://${aws_instance.ollama_instance.private_ip}:11434"
    api_via_port_forward = "ssh -i ./ollama-key -L 11434:${aws_instance.ollama_instance.private_ip}:11434 ec2-user@${aws_instance.bastion_host.public_ip}"
    estimated_cost       = "${lookup(local.cost_estimates, var.instance_type, "unknown")}/day + ~$0.25/day (bastion)"
  }
}

# Resource ID outputs (Tasks 3, 5)
output "security_group_id" {
  description = "Security group ID for the Ollama instance"
  value       = aws_security_group.ollama_sg.id
}

output "launch_template_id" {
  description = "Launch template ID for spot instance management"
  value       = aws_launch_template.ollama_template.id
}

# CloudWatch logging outputs (Task 8)
output "cloudwatch_log_group" {
  description = "CloudWatch log group for Ollama setup logs"
  value       = aws_cloudwatch_log_group.ollama_setup_logs.name
}

output "cloudwatch_log_group_arn" {
  description = "CloudWatch log group ARN"
  value       = aws_cloudwatch_log_group.ollama_setup_logs.arn
}

output "iam_instance_profile" {
  description = "IAM instance profile for CloudWatch logging"
  value       = aws_iam_instance_profile.ollama_instance_profile.name
}

# Service access instructions (Task 7)
output "service_access_instructions" {
  description = "Complete instructions for accessing the Ollama service"
  value       = <<-EOT
    
    🚀 Ollama Service Access Instructions
    =====================================
    
    Instance Details:
    - Private IP: ${aws_instance.ollama_instance.private_ip}
    - Instance Type: ${var.instance_type}
    - Region: ${var.region}
    - Availability Zone: ${var.availability_zone}
    
    Connection Options:
    -------------------
    
    Option 1: AWS Systems Manager Session Manager (Recommended - No SSH keys needed)
    1. Via AWS Console:
       - Go to EC2 Console → Instances → Select instance → Connect → Session Manager
    
    2. Via AWS CLI:
       aws ssm start-session --target ${aws_instance.ollama_instance.id}
    
    3. Via SSH over Session Manager (requires session-manager-plugin):
       ssh -i ./ollama-key ec2-user@${aws_instance.ollama_instance.id} \
         -o ProxyCommand="aws ssm start-session --target %h --document-name AWS-StartSSHSession --parameters 'portNumber=%p'"
    
    Option 2: SSH via Bastion Host (Jump Server)
    1. Connect to bastion first:
       ssh -i ./ollama-key ec2-user@${aws_instance.bastion_host.public_ip}
    
    2. Direct jump connection (single command):
       ssh -i ./ollama-key -J ec2-user@${aws_instance.bastion_host.public_ip} ec2-user@${aws_instance.ollama_instance.private_ip}
    
    3. Port forwarding through bastion (for API access):
       ssh -i ./ollama-key -L 11434:${aws_instance.ollama_instance.private_ip}:11434 ec2-user@${aws_instance.bastion_host.public_ip}
       # Then access API at: http://localhost:11434
    
    Ollama API Access:
    ------------------
    1. Health Check:
       curl http://${aws_instance.ollama_instance.private_ip}:11434/api/tags
    
    2. List Available Models:
       curl http://${aws_instance.ollama_instance.private_ip}:11434/api/tags
    
    3. Test Inference (Llama 3.2 8B):
       curl -X POST http://${aws_instance.ollama_instance.private_ip}:11434/api/generate \
         -H "Content-Type: application/json" \
         -d '{"model": "llama3.2:8b", "prompt": "Hello, how are you?", "stream": false}'
    
    Service Management:
    -------------------
    1. Check Ollama service status:
       sudo systemctl status ollama
    
    2. View service logs:
       sudo journalctl -u ollama -f
    
    3. Restart Ollama service:
       sudo systemctl restart ollama
    
    Troubleshooting:
    ----------------
    1. Check setup logs:
       sudo cat /var/log/ollama-setup.log
    
    2. View CloudWatch logs:
       aws logs describe-log-streams --log-group-name ${aws_cloudwatch_log_group.ollama_setup_logs.name}
    
    3. Run health check:
       sudo /usr/local/bin/ollama-health-check.sh
    
    4. Run system monitor:
       sudo /usr/local/bin/ollama-monitor.sh
    
    5. Verify GPU availability (g5 instances):
       nvidia-smi
    
    6. Check disk space:
       df -h
    
    Cost Information:
    -----------------
    - Estimated daily cost: ${lookup(local.cost_estimates, var.instance_type, "unknown")}/day (on-demand pricing)
    - Instance type: ${var.instance_type}
    
    Note: This is an on-demand instance for testing purposes.
    
  EOT
}

# Configuration validation output (available now)
output "configuration_summary" {
  description = "Summary of the Terraform configuration"
  value = {
    region            = var.region
    availability_zone = var.availability_zone
    instance_type     = var.instance_type
    ollama_model      = var.ollama_model
    estimated_cost    = "${lookup(local.cost_estimates, var.instance_type, "unknown")}/day (on-demand pricing)"
    model_size        = lookup(local.model_info, var.ollama_model, {size = "unknown", ram_required = "unknown"})
  }
}

# Data source validation outputs (Task 2)
output "infrastructure_info" {
  description = "Information about existing AWS infrastructure"
  value = {
    vpc_id          = data.aws_vpc.default.id
    vpc_cidr        = data.aws_vpc.default.cidr_block
    subnet_id       = data.aws_subnet.default.id
    subnet_cidr     = data.aws_subnet.default.cidr_block
    ami_id          = data.aws_ami.amazon_linux_gpu.id
    ami_name        = data.aws_ami.amazon_linux_gpu.name
    ami_description = data.aws_ami.amazon_linux_gpu.description
  }
}

# Local values for cost estimates and model information
locals {
  cost_estimates = {
    "t2.small"     = "~$0.60"
    "t2.medium"    = "~$1.20"
    "t3.medium"    = "~$1.20"
    "t3.large"     = "~$2.40"
    "t3.xlarge"    = "~$4.80"
    "m5.large"     = "~$2.88"
    "m5.xlarge"    = "~$5.76"
    "m5.2xlarge"   = "~$11.52"
    "m5.4xlarge"   = "~$23.04"
    "c5.large"     = "~$2.40"
    "c5.xlarge"    = "~$4.80"
    "c5.2xlarge"   = "~$9.60"
    "c5.4xlarge"   = "~$19.20"
    "g4dn.xlarge"  = "~$12.72"
    "g4dn.2xlarge" = "~$22.56"
    "g5.xlarge"    = "~$30.24"
    "g5.2xlarge"   = "~$56.16"
  }
  
  model_info = {
    "llama3.2:1b"   = { size = "~1GB", ram_required = "2GB+" }
    "llama3.2:3b"   = { size = "~2GB", ram_required = "4GB+" }
    "llama3.1:8b"   = { size = "~4.7GB", ram_required = "8GB+" }
    "llama3:8b"     = { size = "~4.7GB", ram_required = "8GB+" }
    "mistral:7b"    = { size = "~4.1GB", ram_required = "8GB+" }
    "qwen2.5:7b"    = { size = "~4.4GB", ram_required = "8GB+" }
    "codellama:13b" = { size = "~7.3GB", ram_required = "16GB+" }
    "llama3.1:70b"  = { size = "~40GB", ram_required = "64GB+" }
    "phi3:3.8b"     = { size = "~2.2GB", ram_required = "4GB+" }
    "gemma2:9b"     = { size = "~5.4GB", ram_required = "8GB+" }
  }
}