# Secrets Manager holds the Massive API key so it never lives in plaintext env

resource "aws_secretsmanager_secret" "massive" {
  name        = "${var.project_name}/massive-api-key"
  description = "Massive API key for the stocks ingestion Lambda."

  # Allow immediate re-create with the same name during teardown/redeploy cycles.
  recovery_window_in_days = 0

  tags = {
    Component = "ingestion"
  }
}

resource "aws_secretsmanager_secret_version" "massive" {
  secret_id     = aws_secretsmanager_secret.massive.id
  secret_string = jsonencode({ MASSIVE_API_KEY = var.massive_api_key })
}
