# composes the child modules that make up the pipeline

# DynamoDB table holding the daily winning stock
module "dynamodb" {
  source     = "./modules/dynamodb"
  table_name = "${var.project_name}-movers"
}
