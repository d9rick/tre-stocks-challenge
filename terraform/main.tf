# composes the child modules that make up the pipeline

# DynamoDB table holding the daily winning stock
module "dynamodb" {
  source     = "./modules/dynamodb"
  table_name = "${var.project_name}-movers"
}

# Ingestion pipeline with the daily cron to trigger the lambda and write to db
module "ingestion" {
  source = "./modules/ingestion"

  project_name        = var.project_name
  function_name       = "${var.project_name}-ingestion"
  table_name          = module.dynamodb.table_name
  table_arn           = module.dynamodb.table_arn
  massive_api_key     = var.massive_api_key
  schedule_expression = var.schedule_expression
}

# Retrieval API: API Gateway -> Lambda -> reads winners from DynamoDB
module "api" {
  source = "./modules/api"

  project_name  = var.project_name
  function_name = "${var.project_name}-api"
  table_name    = module.dynamodb.table_name
  table_arn     = module.dynamodb.table_arn
}
