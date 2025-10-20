# Terraform Operations Instructions

## AWS Credentials Setup

**IMPORTANT**: Always source the `.env` file before running any Terraform commands to ensure AWS credentials are available.

### Required Commands Before Any Terraform Operation

```bash
# Navigate to terraform directory
cd terraform

# Source AWS credentials
source .env

# Verify credentials are loaded
echo "AWS_ACCESS_KEY_ID: $AWS_ACCESS_KEY_ID"
echo "AWS_DEFAULT_REGION: $AWS_DEFAULT_REGION"
```

## Standard Terraform Workflow

### 1. Validation
```bash
# Source credentials first
source .env

# Validate configuration
terraform validate
```

### 2. Planning
```bash
# Source credentials first
source .env

# Run plan with variables
terraform plan -var-file="terraform.tfvars"

# For detailed exit codes (useful for CI/CD)
terraform plan -var-file="terraform.tfvars" -detailed-exitcode
```

### 3. Applying Changes
```bash
# Source credentials first
source .env

# Apply with auto-approve (use carefully)
terraform apply -var-file="terraform.tfvars" -auto-approve

# Apply with manual confirmation
terraform apply -var-file="terraform.tfvars"
```

### 4. Destroying Resources
```bash
# Source credentials first
source .env

# Destroy all resources
terraform destroy -var-file="terraform.tfvars"
```

### 5. Formatting and Linting
```bash
# Format Terraform files (no AWS credentials needed)
terraform fmt

# Check formatting
terraform fmt -check

# But for validation, always source first
source .env && terraform validate
```

## Quick Test Commands

### Complete Validation Test
```bash
cd terraform
source .env
terraform fmt
terraform validate
terraform plan -var-file="terraform.tfvars"
```

### One-liner for Quick Validation
```bash
cd terraform && source .env && terraform validate && terraform plan -var-file="terraform.tfvars"
```

## Troubleshooting

### Common Issues

1. **"No valid credential sources found"**
   - Solution: Run `source .env` before the terraform command

2. **"Access Denied" errors**
   - Check if `.env` file exists and contains valid credentials
   - Verify AWS credentials with: `aws sts get-caller-identity`

3. **Region mismatch errors**
   - Ensure `AWS_DEFAULT_REGION` in `.env` matches `region` in `terraform.tfvars`

### Verification Commands
```bash
# Check if credentials are loaded
env | grep AWS

# Test AWS connectivity
aws sts get-caller-identity

# Check current region
aws configure get region
```

## Best Practices

1. **Always source .env first** - Make it a habit
2. **Use terraform.tfvars** - Keep variables in the dedicated file
3. **Run plan before apply** - Always review changes
4. **Use detailed-exitcode for automation** - Better for scripts and CI/CD
5. **Keep .env secure** - Never commit to version control

## Environment File Structure

The `.env` file should contain:
```bash
export AWS_ACCESS_KEY_ID=your_access_key
export AWS_SECRET_ACCESS_KEY=your_secret_key
export AWS_DEFAULT_REGION=eu-west-1
export AWS_ACCOUNT_ID=your_account_id
```

## Quick Reference Commands

```bash
# Full workflow
cd terraform && source .env && terraform plan -var-file="terraform.tfvars"

# Validate only
cd terraform && source .env && terraform validate

# Format and validate
cd terraform && terraform fmt && source .env && terraform validate
```