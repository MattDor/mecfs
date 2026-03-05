# =============================================================================
# AWS Amplify Hosting — Frontend (Astro SSR with Node adapter)
# =============================================================================

resource "aws_amplify_app" "frontend" {
  name       = "${var.project_name}-${var.environment}"
  repository = var.github_repository

  # GitHub access token for repo connection
  access_token = var.github_access_token

  platform = "WEB_COMPUTE" # SSR support (Node adapter)

  # Build settings (from amplify.yml in the repo)
  build_spec = file("${path.module}/../amplify.yml")

  # Environment variables — injected into the build
  environment_variables = {
    PUBLIC_USER_POOL_ID        = aws_cognito_user_pool.main.id
    PUBLIC_USER_POOL_CLIENT_ID = aws_cognito_user_pool_client.web.id
    PUBLIC_IDENTITY_POOL_ID    = aws_cognito_identity_pool.main.id
    PUBLIC_AWS_REGION          = var.aws_region
    PUBLIC_STORAGE_BUCKET      = aws_s3_bucket.downloads.bucket
    PUBLIC_DISCOURSE_URL       = "http://${aws_eip.discourse.public_ip}"
    DISCOURSE_SSO_SECRET       = var.discourse_sso_secret
  }

  # Custom rules: SPA-style routing for Astro
  custom_rule {
    source = "/<*>"
    status = "404-200"
    target = "/index.html"
  }

  tags = local.tags
}

# =============================================================================
# Branch — main branch auto-deploy
# =============================================================================

resource "aws_amplify_branch" "main" {
  app_id      = aws_amplify_app.frontend.id
  branch_name = var.github_branch

  framework = "Astro"
  stage     = var.environment == "prod" ? "PRODUCTION" : "DEVELOPMENT"

  environment_variables = {
    NODE_ENV = var.environment == "prod" ? "production" : "development"
  }

  tags = local.tags
}
