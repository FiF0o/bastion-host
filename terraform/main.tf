# Ollama AWS Infrastructure
# This Terraform configuration deploys Ollama with Llama 3.2 8B on AWS EC2 spot instances

# Local values for common configurations
locals {
  common_tags = {
    Name        = "ollama-instance"
    Project     = "ollama-aws-infrastructure"
    Environment = "development"
    ManagedBy   = "terraform"
  }

  # Data source references for easy access
  vpc_id    = data.aws_vpc.default.id
  subnet_id = data.aws_subnet.default.id
  ami_id    = data.aws_ami.amazon_linux_gpu.id
}

# Data sources for existing AWS infrastructure
data "aws_vpc" "default" {
  default = true
}

data "aws_subnet" "default" {
  vpc_id            = data.aws_vpc.default.id
  availability_zone = var.availability_zone
  default_for_az    = true
}

# Get the latest Amazon Linux 2023 AMI with GPU support
data "aws_ami" "amazon_linux_gpu" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# Security group for Ollama instance with restrictive access
resource "aws_security_group" "ollama_sg" {
  name_prefix = "ollama-sg-"
  description = "Security group for Ollama instance - restrictive access from laptop only"
  vpc_id      = local.vpc_id

  # SSH access from laptop IP only
  ingress {
    description = "SSH access from laptop"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.laptop_ip]
  }

  # Ollama API access from laptop IP only
  ingress {
    description = "Ollama API access from laptop"
    from_port   = 11434
    to_port     = 11434
    protocol    = "tcp"
    cidr_blocks = [var.laptop_ip]
  }

  # Outbound HTTPS for package downloads and updates
  egress {
    description = "HTTPS outbound for package downloads"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Outbound HTTP for package downloads and updates
  egress {
    description = "HTTP outbound for package downloads"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # DNS resolution (UDP 53)
  egress {
    description = "DNS resolution"
    from_port   = 53
    to_port     = 53
    protocol    = "udp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # DNS resolution (TCP 53)
  egress {
    description = "DNS resolution TCP"
    from_port   = 53
    to_port     = 53
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "ollama-security-group"
  })
}

# Launch template for spot instance management
resource "aws_launch_template" "ollama_template" {
  name_prefix   = "ollama-template-"
  description   = "Launch template for Ollama spot instances with automated setup"
  image_id      = local.ami_id
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  # VPC security group
  vpc_security_group_ids = [aws_security_group.ollama_sg.id]

  # User data script for automated Ollama setup
  user_data = base64encode(file("${path.module}/user_data.sh"))

  # Block device mapping for root volume
  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_size           = var.root_volume_size
      volume_type           = "gp3"
      iops                  = 3000
      throughput            = 125
      encrypted             = true
      delete_on_termination = true
    }
  }

  # Instance metadata options for security
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
    instance_metadata_tags      = "enabled"
  }

  # Monitoring configuration
  monitoring {
    enabled = true
  }

  # IAM instance profile for CloudWatch logs access
  iam_instance_profile {
    name = aws_iam_instance_profile.ollama_instance_profile.name
  }

  # Network interface configuration for public subnet
  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.ollama_sg.id]
    subnet_id                   = local.subnet_id
    delete_on_termination       = true
  }

  # Instance tags
  tag_specifications {
    resource_type = "instance"
    tags = merge(local.common_tags, {
      Name = "ollama-spot-instance"
    })
  }

  # Volume tags
  tag_specifications {
    resource_type = "volume"
    tags = merge(local.common_tags, {
      Name = "ollama-spot-volume"
    })
  }

  # Network interface tags
  tag_specifications {
    resource_type = "network-interface"
    tags = merge(local.common_tags, {
      Name = "ollama-spot-eni"
    })
  }

  # Lifecycle management
  lifecycle {
    create_before_destroy = true
  }

  tags = merge(local.common_tags, {
    Name = "ollama-launch-template"
  })
}

# EC2 spot instance resource with launch template
resource "aws_instance" "ollama_instance" {
  # Instance configuration
  ami           = data.aws_ami.amazon_linux_gpu.id
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  # Network configuration - public subnet with public IP for internet access
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true
  availability_zone           = var.availability_zone

  # Security group
  vpc_security_group_ids = [aws_security_group.ollama_sg.id]

  # IAM instance profile
  iam_instance_profile = aws_iam_instance_profile.ollama_instance_profile.name

  # User data script
  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    ollama_model = var.ollama_model
  }))

  # Root block device
  root_block_device {
    volume_size           = var.root_volume_size
    volume_type           = "gp3"
    iops                  = 3000
    throughput            = 125
    encrypted             = true
    delete_on_termination = true

    tags = merge(local.common_tags, {
      Name = "ollama-root-volume"
    })
  }

  # Instance tags
  tags = merge(local.common_tags, {
    Name    = "ollama-instance"
    Purpose = "ollama-llm-service"
  })

  # Lifecycle management
  lifecycle {
    create_before_destroy = true
  }

  # Ensure dependencies are created first
  depends_on = [
    aws_security_group.ollama_sg,
    aws_iam_instance_profile.ollama_instance_profile
  ]
}

# CloudWatch log group for user data script logging
resource "aws_cloudwatch_log_group" "ollama_setup_logs" {
  name              = "/aws/ec2/ollama-setup"
  retention_in_days = 7

  tags = merge(local.common_tags, {
    Name        = "ollama-setup-logs"
    Description = "User data script logs for Ollama setup"
  })
}

# IAM role for EC2 instance to write to CloudWatch logs
resource "aws_iam_role" "ollama_instance_role" {
  name_prefix = "ollama-instance-role-"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "ollama-instance-role"
  })
}

# IAM policy for CloudWatch logs access
resource "aws_iam_role_policy" "ollama_cloudwatch_policy" {
  name_prefix = "ollama-cloudwatch-policy-"
  role        = aws_iam_role.ollama_instance_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = [
          aws_cloudwatch_log_group.ollama_setup_logs.arn,
          "${aws_cloudwatch_log_group.ollama_setup_logs.arn}:*"
        ]
      }
    ]
  })
}

# Attach AWS managed policy for Session Manager
resource "aws_iam_role_policy_attachment" "ollama_ssm_policy" {
  role       = aws_iam_role.ollama_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Bastion Host Security Group
resource "aws_security_group" "bastion_sg" {
  name_prefix = "bastion-sg-"
  description = "Security group for bastion host - SSH access from laptop only"
  vpc_id      = data.aws_vpc.default.id

  # SSH access from laptop IP only
  ingress {
    description = "SSH access from laptop"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.laptop_ip]
  }

  # Outbound internet access
  egress {
    description = "All outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.common_tags, {
    Name = "bastion-security-group"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Update Ollama security group to allow SSH from bastion
resource "aws_security_group_rule" "ollama_ssh_from_bastion" {
  type                     = "ingress"
  from_port                = 22
  to_port                  = 22
  protocol                 = "tcp"
  source_security_group_id = aws_security_group.bastion_sg.id
  security_group_id        = aws_security_group.ollama_sg.id
  description              = "SSH access from bastion host"
}

# Bastion Host Instance
resource "aws_instance" "bastion_host" {
  ami           = data.aws_ami.amazon_linux_gpu.id
  instance_type = "t2.micro"  # Small instance for bastion
  key_name      = var.key_pair_name

  # Public subnet with public IP
  subnet_id                   = local.subnet_id
  associate_public_ip_address = true
  availability_zone           = var.availability_zone

  # Security group
  vpc_security_group_ids = [aws_security_group.bastion_sg.id]

  # Simple user data for bastion
  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y htop
    echo "Bastion host setup completed at $(date)" > /home/ec2-user/bastion-ready.txt
    chown ec2-user:ec2-user /home/ec2-user/bastion-ready.txt
  EOF
  )

  # Root block device
  root_block_device {
    volume_size           = 30  # Minimum required by AMI snapshot
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true

    tags = merge(local.common_tags, {
      Name = "bastion-root-volume"
    })
  }

  # Instance tags
  tags = merge(local.common_tags, {
    Name    = "bastion-host"
    Purpose = "ssh-bastion"
  })

  lifecycle {
    create_before_destroy = true
  }
}

# Instance profile for the EC2 instance
resource "aws_iam_instance_profile" "ollama_instance_profile" {
  name_prefix = "ollama-instance-profile-"
  role        = aws_iam_role.ollama_instance_role.name

  tags = merge(local.common_tags, {
    Name = "ollama-instance-profile"
  })
}