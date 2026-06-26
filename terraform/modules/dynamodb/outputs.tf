output "table_name" {
  description = "Name of the created DynamoDB table."
  value       = aws_dynamodb_table.movers.name
}

output "table_arn" {
  description = "ARN of the created DynamoDB table."
  value       = aws_dynamodb_table.movers.arn
}
