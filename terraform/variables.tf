variable "laptop_ip" {
  description = "Developer laptop IP address for SSH access (CIDR format, e.g., 192.168.1.100/32)"
  type        = string

  validation {
    condition     = can(cidrhost(var.laptop_ip, 0))
    error_message = "The laptop_ip must be a valid CIDR block (e.g., 192.168.1.100/32)."
  }
}

variable "key_pair_name" {
  description = "AWS key pair name for SSH access to the EC2 instance"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for running Ollama"
  type        = string
  default     = "t3.medium"

  validation {
    condition = contains([
      "t2.small", "t2.medium", "t3.small", "t3.medium", "t3.large", "t3.xlarge",
      "m5.large", "m5.xlarge", "m5.2xlarge", "m5.4xlarge", "m5.8xlarge",
      "c5.large", "c5.xlarge", "c5.2xlarge", "c5.4xlarge", "c5.9xlarge",
      "g4dn.xlarge", "g4dn.2xlarge", "g4dn.4xlarge", "g4dn.8xlarge",
      "g5.xlarge", "g5.2xlarge", "g5.4xlarge", "g5.8xlarge"
    ], var.instance_type)
    error_message = "Instance type must be from the approved list. Use larger instances for bigger models."
  }
}

variable "ollama_model" {
  description = "Ollama model to download and configure"
  type        = string
  default     = "llama3.2:3b"

  validation {
    condition = contains([
      "llama3.2:1b", "llama3.2:3b", "llama3.1:8b", "llama3.1:70b",
      "llama3:8b", "llama3:70b", "qwen2.5:7b", "qwen2.5:14b", "qwen2.5:32b",
      "mistral:7b", "mixtral:8x7b", "codellama:7b", "codellama:13b", "codellama:34b",
      "phi3:3.8b", "phi3:14b", "gemma2:9b", "gemma2:27b"
    ], var.ollama_model)
    error_message = "Model must be from the supported list. Ensure your instance has enough RAM for the chosen model."
  }
}

variable "availability_zone" {
  description = "AWS availability zone for the EC2 instance"
  type        = string
  default     = "eu-west-1a"

  validation {
    condition     = can(regex("^eu-west-1[a-c]$", var.availability_zone))
    error_message = "Availability zone must be within eu-west-1 region (eu-west-1a, eu-west-1b, or eu-west-1c)."
  }
}

variable "region" {
  description = "AWS region for deployment"
  type        = string
  default     = "eu-west-1"

  validation {
    condition     = var.region == "eu-west-1"
    error_message = "Region must be eu-west-1 as specified in requirements."
  }
}

variable "root_volume_size" {
  description = "Size of the root EBS volume in GB"
  type        = number
  default     = 50

  validation {
    condition     = var.root_volume_size >= 30 && var.root_volume_size <= 100
    error_message = "Root volume size must be between 30 and 100 GB."
  }
}

variable "spot_price" {
  description = "Maximum spot price for the instance (leave empty for on-demand price)"
  type        = string
  default     = ""

  validation {
    condition     = var.spot_price == "" || can(tonumber(var.spot_price))
    error_message = "Spot price must be a valid number or empty string."
  }
}