# Root outputs

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table storing daily top movers."
  value       = module.dynamodb.table_name
}

output "dynamodb_table_arn" {
  description = "ARN of the DynamoDB table (used to scope IAM policies later)."
  value       = module.dynamodb.table_arn
}
