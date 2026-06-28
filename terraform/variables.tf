# Root input variables

variable "aws_region" {
  description = "AWS region for all resources."
  type        = string
  default     = "us-east-2"
}

variable "aws_profile" {
  description = "Local AWS CLI named profile Terraform authenticates with."
  type        = string
  default     = "pennymac"
}

variable "project_name" {
  description = "Project identifier used for resource naming and tagging."
  type        = string
  default     = "tre-stocks-challenge"
}

variable "watchlist" {
  description = "Stock tickers to track for the daily top-mover calculation."
  type        = list(string)
  default     = ["AAPL", "MSFT", "GOOGL", "AMZN", "TSLA", "NVDA"]
}

variable "massive_api_key" {
  description = "Massive API key. Supply via TF_VAR_massive_api_key"
  type        = string
  sensitive   = true
}

variable "schedule_expression" {
  description = "EventBridge schedule for the daily ingestion run (UTC)."
  type        = string
  default     = "cron(0 23 * * ? *)"
}
