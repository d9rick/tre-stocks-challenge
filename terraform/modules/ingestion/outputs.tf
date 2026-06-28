output "function_name" {
  description = "Name of the ingestion Lambda function."
  value       = aws_lambda_function.ingestion.function_name
}

output "function_arn" {
  description = "ARN of the ingestion Lambda function."
  value       = aws_lambda_function.ingestion.arn
}

output "secret_name" {
  description = "Name of the Secrets Manager secret holding the Massive API key."
  value       = aws_secretsmanager_secret.massive.name
}

output "secret_arn" {
  description = "ARN of the Secrets Manager secret."
  value       = aws_secretsmanager_secret.massive.arn
}

output "schedule_rule_name" {
  description = "Name of the EventBridge rule driving the daily run."
  value       = aws_cloudwatch_event_rule.daily.name
}
