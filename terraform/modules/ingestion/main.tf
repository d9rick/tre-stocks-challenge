# daily EventBridge cron -> Lambda -> DynamoDB

locals {
  source_dir = "${path.module}/../../../lambdas/ingestion"
  build_dir  = "${path.module}/build"
  zip_path   = "${path.module}/ingestion.zip"
}

# Install deps + stage code into build/ whenever the source changes
resource "null_resource" "build" {
  triggers = {
    handler      = filemd5("${local.source_dir}/handler.py")
    mover        = filemd5("${local.source_dir}/mover.py")
    requirements = filemd5("${local.source_dir}/requirements.txt")
    build_script = filemd5("${path.module}/build.ps1")
  }

  provisioner "local-exec" {
    interpreter = ["powershell", "-ExecutionPolicy", "Bypass", "-Command"]
    command     = "& \"${path.module}/build.ps1\" -SourceDir \"${local.source_dir}\" -BuildDir \"${local.build_dir}\""
  }
}

# Zip the staged build directory into the deployment package after building
data "archive_file" "lambda" {
  type        = "zip"
  source_dir  = local.build_dir
  output_path = local.zip_path

  depends_on = [null_resource.build]
}

resource "aws_cloudwatch_log_group" "lambda" {
  name              = "/aws/lambda/${var.function_name}"
  retention_in_days = var.log_retention_days

  tags = {
    Component = "ingestion"
  }
}

resource "aws_lambda_function" "ingestion" {
  function_name = var.function_name
  role          = aws_iam_role.lambda.arn
  runtime       = "python3.12"
  handler       = "handler.lambda_handler"
  timeout       = var.lambda_timeout
  memory_size   = var.lambda_memory

  filename         = data.archive_file.lambda.output_path
  source_code_hash = data.archive_file.lambda.output_base64sha256

  environment {
    variables = {
      TABLE_NAME         = var.table_name
      MASSIVE_SECRET_ARN = aws_secretsmanager_secret.massive.arn
      MOVER_PARTITION    = var.mover_partition
    }
  }

  # Ensure the policy and log group exist before first invocation.
  depends_on = [
    aws_iam_role_policy.lambda,
    aws_cloudwatch_log_group.lambda,
  ]

  tags = {
    Component = "ingestion"
  }
}

# Daily schedule
resource "aws_cloudwatch_event_rule" "daily" {
  name                = "${var.function_name}-daily"
  description         = "Triggers the stocks ingestion Lambda once a day."
  schedule_expression = var.schedule_expression

  tags = {
    Component = "ingestion"
  }
}

resource "aws_cloudwatch_event_target" "lambda" {
  rule      = aws_cloudwatch_event_rule.daily.name
  target_id = "ingestion-lambda"
  arn       = aws_lambda_function.ingestion.arn
}

resource "aws_lambda_permission" "events" {
  statement_id  = "AllowEventBridgeInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.ingestion.function_name
  principal     = "events.amazonaws.com"
  source_arn    = aws_cloudwatch_event_rule.daily.arn
}
