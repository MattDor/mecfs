# =============================================================================
# EC2 Instance for Discourse Forum (Docker-based)
# =============================================================================

# Latest Ubuntu 22.04 LTS AMI
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# =============================================================================
# Security Group — Discourse
# =============================================================================

resource "aws_security_group" "discourse" {
  name        = "${var.project_name}-discourse"
  description = "Security group for Discourse forum"
  vpc_id      = data.aws_vpc.default.id

  # HTTP
  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # HTTPS
  ingress {
    description = "HTTPS"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SSH (restricted)
  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }

  # All outbound
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(local.tags, { Name = "${var.project_name}-discourse" })
}

# =============================================================================
# SSH Key Pair (optional — only created if ssh_public_key is set)
# =============================================================================

resource "aws_key_pair" "discourse" {
  count      = var.ssh_public_key != "" ? 1 : 0
  key_name   = "${var.project_name}-discourse"
  public_key = var.ssh_public_key
  tags       = local.tags
}

# =============================================================================
# EC2 Instance
# =============================================================================

resource "aws_instance" "discourse" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = var.discourse_instance_type
  vpc_security_group_ids = [aws_security_group.discourse.id]
  key_name               = var.ssh_public_key != "" ? aws_key_pair.discourse[0].key_name : null

  root_block_device {
    volume_size           = var.discourse_volume_size
    volume_type           = "gp3"
    encrypted             = true
    delete_on_termination = true
  }

  # Bootstrap script: Install Docker and prepare for Discourse
  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -euo pipefail

    # Update system
    apt-get update && apt-get upgrade -y

    # Install Docker
    curl -fsSL https://get.docker.com | sh

    # Install useful tools
    apt-get install -y git curl wget htop

    # Clone Discourse Docker
    git clone https://github.com/discourse/discourse_docker.git /var/discourse

    # Create a marker file indicating setup is ready
    touch /home/ubuntu/discourse-ready

    echo "=== Discourse Docker is ready ==="
    echo "SSH in and run: cd /var/discourse && sudo ./discourse-setup"
  EOF
  )

  tags = merge(local.tags, { Name = "${var.project_name}-discourse" })
}

# =============================================================================
# Elastic IP — Stable public IP for Discourse
# =============================================================================

resource "aws_eip" "discourse" {
  instance = aws_instance.discourse.id
  domain   = "vpc"
  tags     = merge(local.tags, { Name = "${var.project_name}-discourse" })
}
