# =============================================================================
# S3 Bucket — Document Downloads (PDFs, fact sheets, guides)
# =============================================================================

resource "aws_s3_bucket" "downloads" {
  bucket = "${var.project_name}-downloads-${var.environment}-${data.aws_caller_identity.current.account_id}"
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "downloads" {
  bucket = aws_s3_bucket.downloads.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "downloads" {
  bucket = aws_s3_bucket.downloads.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_cors_configuration" "downloads" {
  bucket = aws_s3_bucket.downloads.id

  cors_rule {
    allowed_headers = ["*"]
    allowed_methods = ["GET", "HEAD"]
    allowed_origins = ["*"] # Restrict to your domain in production
    expose_headers  = ["ETag"]
    max_age_seconds = 3600
  }
}

# =============================================================================
# S3 Bucket — Discourse Backups
# =============================================================================

resource "aws_s3_bucket" "discourse_backups" {
  bucket = "${var.project_name}-discourse-backups-${var.environment}-${data.aws_caller_identity.current.account_id}"
  tags   = local.tags
}

resource "aws_s3_bucket_versioning" "discourse_backups" {
  bucket = aws_s3_bucket.discourse_backups.id
  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "discourse_backups" {
  bucket = aws_s3_bucket.discourse_backups.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "discourse_backups" {
  bucket = aws_s3_bucket.discourse_backups.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lifecycle rule: Keep backups for 90 days, then move to Glacier
resource "aws_s3_bucket_lifecycle_configuration" "discourse_backups" {
  bucket = aws_s3_bucket.discourse_backups.id

  rule {
    id     = "backup-lifecycle"
    status = "Enabled"

    filter {}

    transition {
      days          = 30
      storage_class = "STANDARD_IA"
    }

    transition {
      days          = 90
      storage_class = "GLACIER"
    }

    expiration {
      days = 365
    }
  }
}

# =============================================================================
# IAM User for Discourse — S3 backup access (used in Discourse admin settings)
# =============================================================================

resource "aws_iam_user" "discourse_backup" {
  name = "${var.project_name}-discourse-backup"
  tags = local.tags
}

resource "aws_iam_access_key" "discourse_backup" {
  user = aws_iam_user.discourse_backup.name
}

resource "aws_iam_user_policy" "discourse_backup_s3" {
  name = "s3-backup-access"
  user = aws_iam_user.discourse_backup.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:DeleteObject",
        ]
        Resource = [
          aws_s3_bucket.discourse_backups.arn,
          "${aws_s3_bucket.discourse_backups.arn}/*",
        ]
      }
    ]
  })
}
