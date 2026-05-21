resource "aws_secretsmanager_secret" "database_credentials" {
  name                    = "${var.name_prefix}/wordpress/database"
  description             = "WordPress database credentials for the AWS lab stack"
  recovery_window_in_days = var.recovery_window_in_days

  tags = {
    Name = "${var.name_prefix}-database-credentials"
  }
}

resource "aws_secretsmanager_secret_version" "database_credentials" {
  secret_id = aws_secretsmanager_secret.database_credentials.id

  secret_string = jsonencode({
    engine   = "mariadb"
    host     = var.db_host
    port     = 3306
    dbname   = var.db_name
    username = var.db_username
    password = var.db_password
  })
}
