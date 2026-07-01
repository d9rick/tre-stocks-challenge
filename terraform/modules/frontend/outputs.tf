output "bucket_name" {
  description = "Name of the S3 bucket serving the SPA assets."
  value       = aws_s3_bucket.site.bucket
}

output "distribution_id" {
  description = "CloudFront distribution ID (used for cache invalidation on deploy)."
  value       = aws_cloudfront_distribution.this.id
}

output "url" {
  description = "Public HTTPS URL of the dashboard."
  value       = "https://${aws_cloudfront_distribution.this.domain_name}"
}
