# composes the child modules that make up the pipeline

locals {
  # Consistent, predictable resource names derived from the project name.
  table_name = "${var.project_name}-movers"
}

# DynamoDB table holding the daily winning stock
module "dynamodb" {
  source     = "./modules/dynamodb"
  table_name = local.table_name
}
