# DynamoDB table for the daily "top mover"

resource "aws_dynamodb_table" "movers" {
  name = var.table_name

  # no cost accrued for small project like this
  billing_mode = "PAY_PER_REQUEST"

  # partition key
  hash_key  = "pk"
  range_key = "date"

  attribute {
    name = "pk"
    type = "S"
  }

  attribute {
    name = "date"
    type = "S"
  }

  tags = {
    Component = "storage"
  }
}
