variable "project_name" {
  description = "Project identifier used for resource naming and the bucket prefix."
  type        = string
}

variable "api_url" {
  description = "Full GET /movers URL baked into the SPA at build time (VITE_API_URL)."
  type        = string
}

variable "aws_profile" {
  description = "Local AWS CLI named profile the deploy script uses for s3 sync / invalidation."
  type        = string
  default     = ""
}

variable "region" {
  description = "AWS region for the S3 bucket."
  type        = string
}

variable "price_class" {
  description = "CloudFront price class. PriceClass_100 (US/EU) is the cheapest and Free-Tier friendly."
  type        = string
  default     = "PriceClass_100"
}
