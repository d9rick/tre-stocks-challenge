# Root outputs

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table storing daily top movers."
  value       = module.dynamodb.table_name
}

output "dynamodb_table_arn" {
  description = "ARN of the DynamoDB table (used to scope IAM policies later)."
  value       = module.dynamodb.table_arn
}

output "ingestion_function_name" {
  description = "Name of the ingestion Lambda function."
  value       = module.ingestion.function_name
}

output "massive_secret_name" {
  description = "Secrets Manager secret holding the Massive API key."
  value       = module.ingestion.secret_name
}

output "ingestion_schedule_rule" {
  description = "EventBridge rule driving the daily ingestion run."
  value       = module.ingestion.schedule_rule_name
}

output "api_movers_url" {
  description = "Public URL for the GET /movers endpoint."
  value       = module.api.movers_url
}

output "frontend_url" {
  description = "Public HTTPS URL of the dashboard (CloudFront)."
  value       = module.frontend.url
}

output "frontend_bucket" {
  description = "S3 bucket serving the SPA assets."
  value       = module.frontend.bucket_name
}

output "frontend_distribution_id" {
  description = "CloudFront distribution ID for the SPA (used for cache invalidation)."
  value       = module.frontend.distribution_id
}
