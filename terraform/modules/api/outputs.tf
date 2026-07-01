output "function_name" {
  description = "Name of the retrieval API Lambda function."
  value       = aws_lambda_function.api.function_name
}

output "invoke_url" {
  description = "Base invoke URL for the API stage."
  value       = aws_api_gateway_stage.this.invoke_url
}

output "movers_url" {
  description = "Full URL for the GET /movers endpoint."
  value       = "${aws_api_gateway_stage.this.invoke_url}/movers"
}
