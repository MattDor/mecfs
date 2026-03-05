variable "aws_region" {
  description = "AWS Region for all resources"
  type        = string
  default     = "eu-central-1"
}

variable "project_name" {
  description = "Project name used for naming resources"
  type        = string
  default     = "mecfs"
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  default     = "dev"
}

# =============================================================================
# EC2 / Discourse
# =============================================================================

variable "discourse_instance_type" {
  description = "EC2 instance type for Discourse (min 2GB RAM)"
  type        = string
  default     = "t3.small"
}

variable "discourse_volume_size" {
  description = "Root EBS volume size in GB for Discourse"
  type        = number
  default     = 30
}

variable "ssh_public_key" {
  description = "SSH public key for EC2 access. Provide content of ~/.ssh/id_rsa.pub or similar."
  type        = string
  default     = ""
}

variable "ssh_allowed_cidr" {
  description = "CIDR block allowed for SSH access (e.g. your IP: 1.2.3.4/32). Use 0.0.0.0/0 only for testing."
  type        = string
  default     = "0.0.0.0/0"
}

# =============================================================================
# SES
# =============================================================================

variable "ses_email_identity" {
  description = "Email address to verify in SES for Discourse SMTP (e.g. noreply@yourdomain.com)"
  type        = string
  default     = ""
}

# =============================================================================
# Amplify Hosting
# =============================================================================

variable "github_repository" {
  description = "GitHub repository URL (e.g., https://github.com/user/mecfs)"
  type        = string
  default     = ""
}

variable "github_access_token" {
  description = "GitHub Personal Access Token with repo scope for Amplify to access the repository"
  type        = string
  sensitive   = true
  default     = ""
}

variable "github_branch" {
  description = "Git branch to deploy"
  type        = string
  default     = "main"
}

# =============================================================================
# Discourse SSO
# =============================================================================

variable "discourse_sso_secret" {
  description = "Shared secret for DiscourseConnect SSO. Generate with: openssl rand -hex 32"
  type        = string
  sensitive   = true
  default     = ""
}
