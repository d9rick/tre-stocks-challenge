variable "project_name" {
  description = "Project identifier used for resource naming."
  type        = string
}

variable "function_name" {
  description = "Name of the ingestion Lambda function."
  type        = string
}

variable "table_name" {
  description = "DynamoDB table the Lambda writes the daily winner to."
  type        = string
}

variable "table_arn" {
  description = "ARN of the DynamoDB table (used to scope the IAM policy)."
  type        = string
}

variable "massive_api_key" {
  description = "Massive API key. Supply via TF_VAR_massive_api_key, never commit it."
  type        = string
  sensitive   = true
}

variable "mover_partition" {
  description = "Partition key value used for every stored winner."
  type        = string
  default     = "MOVER"
}

variable "schedule_expression" {
  description = "EventBridge schedule for the daily run (UTC). Default: 23:00 UTC daily, after US market close."
  type        = string
  default     = "cron(0 23 * * ? *)"
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds. Must cover the per-ticker rate-limit sleeps."
  type        = number
  default     = 300
}

variable "lambda_memory" {
  description = "Lambda memory in MB."
  type        = number
  default     = 128
}

variable "log_retention_days" {
  description = "CloudWatch log retention for the Lambda."
  type        = number
  default     = 14
}
