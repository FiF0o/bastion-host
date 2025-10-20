# Implementation Plan

- [x] 1. Set up Terraform project structure and provider configuration
  - Create main Terraform files (main.tf, variables.tf, outputs.tf, terraform.tf)
  - Configure AWS provider for eu-west-1 region
  - Define input variables for laptop IP, key pair, and instance configuration
  - _Requirements: 3.1, 3.2_

- [x] 2. Implement data sources for existing AWS infrastructure
  - Create data source for default VPC in eu-west-1
  - Create data source for default subnet in specified availability zone
  - Create data source for latest Amazon Linux 2023 AMI with GPU support
  - _Requirements: 5.1, 6.1_

- [x] 3. Create security group with restrictive access rules
  - Implement security group allowing SSH (port 22) from laptop IP only
  - Add inbound rule for Ollama API (port 11434) from laptop IP only
  - Configure outbound rules for HTTPS/HTTP (initial setup only)
  - Write validation for IP address format in variables
  - _Requirements: 2.1, 2.2, 2.3_

- [x] 4. Create user data script for automated Ollama setup
  - Write bash script for system updates and NVIDIA driver verification
  - Implement native Ollama installation (no Docker)
  - Add Llama 3.2 8B model download with retry logic
  - Configure Ollama with increased token limits (8192 context)
  - Enable GPU acceleration and optimize for g5.xlarge
  - _Requirements: 1.1, 1.2, 4.1, 4.2, 4.3_

- [x] 5. Implement launch template for spot instance management
  - Create launch template with g5.xlarge instance type
  - Configure AMI, security group, and key pair associations
  - Embed user data script for automated setup
  - Set up spot instance configuration with persistent requests
  - _Requirements: 6.1, 6.2, 6.3_

- [x] 6. Create EC2 spot instance resource with launch template
  - Implement spot instance request using launch template
  - Configure instance in private subnet with no public IP
  - Set availability zone to eu-west-1a for simplicity
  - Add proper tags for resource identification
  - _Requirements: 1.1, 5.1, 6.1_

- [x] 7. Configure Terraform outputs for connection details
  - Output private IP address of the EC2 instance
  - Generate SSH connection command with private key path
  - Output Ollama API URL using private IP
  - Add instructions for accessing the service
  - _Requirements: 3.3_

- [x] 8. Add error handling and logging configuration
  - Implement comprehensive logging in user data script
  - Add error handling for common failure scenarios (GPU drivers, model download)
  - Create CloudWatch log group for user data script output
  - Add validation checks for successful Ollama installation
  - _Requirements: 4.4, 6.5_

- [ ] 9. Create Terraform validation and testing configuration
  - Add terraform validation rules and formatting
  - Create example terraform.tfvars file with placeholder values
  - Write README with deployment instructions and prerequisites
  - Add troubleshooting guide for common issues
  - _Requirements: 3.1, 3.2, 3.3_

- [ ] 10. Implement service health checks and verification scripts
  - Create bash script to verify Ollama service status
  - Add API health check commands for testing connectivity
  - Implement simple inference test for Llama 3.2 8B model
  - Create monitoring script for spot instance status
  - _Requirements: 4.3, 4.4, 6.5_

- [ ] 11. Implement comprehensive spot interruption monitoring and recovery (Advanced)
  - Create Auto Scaling Group with min/max/desired capacity of 1 for automatic replacement
  - Configure ASG to use launch template for seamless instance recovery
  - Create systemd service to monitor EC2 instance metadata for interruption notices
  - Implement 2-minute warning handler that gracefully stops Ollama service
  - Add CloudWatch Events rule to capture spot interruption events
  - Write recovery verification script to test Auto Scaling Group replacement
  - Add logging for interruption events and recovery timeline
  - Update user data script to include spot interruption monitoring daemon
  - _Requirements: 6.2, 6.3, 6.4, 6.5_