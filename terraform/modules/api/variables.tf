variable "project_name" {
  description = "Project identifier used for resource naming."
  type        = string
}

variable "function_name" {
  description = "Name of the retrieval API Lambda function."
  type        = string
}

variable "table_name" {
  description = "DynamoDB table the API reads winners from."
  type        = string
}

variable "table_arn" {
  description = "ARN of the DynamoDB table (used to scope the IAM policy)."
  type        = string
}

variable "mover_partition" {
  description = "Partition key value the winners are stored under."
  type        = string
  default     = "MOVER"
}

variable "days" {
  description = "Number of recent days the API returns."
  type        = number
  default     = 7
}

variable "cors_origin" {
  description = "Value for the Access-Control-Allow-Origin header."
  type        = string
  default     = "*"
}

variable "stage_name" {
  description = "API Gateway stage name."
  type        = string
  default     = "prod"
}

variable "lambda_timeout" {
  description = "Lambda timeout in seconds."
  type        = number
  default     = 10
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
