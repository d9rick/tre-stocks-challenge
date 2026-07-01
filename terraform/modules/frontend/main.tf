# Static SPA hosting: private S3 bucket fronted by CloudFront (HTTPS + CDN).
# The bucket is never public; CloudFront reaches it through an Origin Access
# Control (OAC), and a bucket policy trusts only this distribution.

data "aws_caller_identity" "current" {}

locals {
  # Account id keeps the bucket name globally unique without a random suffix.
  bucket_name  = "${var.project_name}-frontend-${data.aws_caller_identity.current.account_id}"
  frontend_dir = abspath("${path.module}/../../../frontend")
}

# ---- S3 origin bucket (private) ----

resource "aws_s3_bucket" "site" {
  bucket = local.bucket_name

  tags = {
    Component = "frontend"
  }
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# ---- CloudFront distribution ----

resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.project_name}-frontend-oac"
  description                       = "OAC for the stocks dashboard SPA bucket."
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Managed policy: cache static assets aggressively, ignore cookies/query strings.
data "aws_cloudfront_cache_policy" "optimized" {
  name = "Managed-CachingOptimized"
}

resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  default_root_object = "index.html"
  comment             = "${var.project_name} SPA"
  price_class         = var.price_class

  origin {
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_id                = "s3-${aws_s3_bucket.site.id}"
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }

  default_cache_behavior {
    target_origin_id       = "s3-${aws_s3_bucket.site.id}"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_id        = data.aws_cloudfront_cache_policy.optimized.id
    compress               = true
  }

  # SPA fallback: S3 returns 403 for unknown keys, so route them to index.html.
  custom_error_response {
    error_code         = 403
    response_code      = 200
    response_page_path = "/index.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # Default *.cloudfront.net certificate — free HTTPS, no custom domain needed.
  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Component = "frontend"
  }
}

# Allow only this CloudFront distribution to read objects from the bucket.
data "aws_iam_policy_document" "site" {
  statement {
    sid       = "AllowCloudFrontRead"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.this.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = data.aws_iam_policy_document.site.json
}

# ---- Build + deploy the SPA (Windows PowerShell, matches the ingestion module) ----
# Builds with the real API URL, syncs dist/ to the bucket, and invalidates the CDN.
resource "null_resource" "deploy" {
  triggers = {
    src     = sha1(join("", [for f in fileset(local.frontend_dir, "src/**") : filemd5("${local.frontend_dir}/${f}")]))
    index   = filemd5("${local.frontend_dir}/index.html")
    pkg     = filemd5("${local.frontend_dir}/package.json")
    vite    = filemd5("${local.frontend_dir}/vite.config.js")
    api_url = var.api_url
    script  = filemd5("${path.module}/deploy.ps1")
  }

  provisioner "local-exec" {
    interpreter = ["powershell", "-ExecutionPolicy", "Bypass", "-Command"]
    command     = "& \"${path.module}/deploy.ps1\" -FrontendDir \"${local.frontend_dir}\" -BucketName \"${aws_s3_bucket.site.bucket}\" -DistributionId \"${aws_cloudfront_distribution.this.id}\" -ApiUrl \"${var.api_url}\" -AwsProfile \"${var.aws_profile}\" -Region \"${var.region}\""
  }

  depends_on = [
    aws_s3_bucket_policy.site,
    aws_cloudfront_distribution.this,
  ]
}
