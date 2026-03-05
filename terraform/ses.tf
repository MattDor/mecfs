# =============================================================================
# SES — Email Identity for Discourse notifications
# =============================================================================

# Verify the sender email address (required while in Sandbox)
resource "aws_ses_email_identity" "discourse" {
  count = var.ses_email_identity != "" ? 1 : 0
  email = var.ses_email_identity
}

# =============================================================================
# IAM User for Discourse SMTP — SES send-only access
# =============================================================================

resource "aws_iam_user" "discourse_ses" {
  name = "${var.project_name}-discourse-ses"
  tags = local.tags
}

resource "aws_iam_access_key" "discourse_ses" {
  user = aws_iam_user.discourse_ses.name
}

resource "aws_iam_user_policy" "discourse_ses" {
  name = "ses-send-email"
  user = aws_iam_user.discourse_ses.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ses:SendEmail",
          "ses:SendRawEmail",
        ]
        Resource = "*"
      }
    ]
  })
}
