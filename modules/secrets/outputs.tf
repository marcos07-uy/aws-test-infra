output "database_credentials_secret_arn" {
  description = "ARN of the database credentials secret."
  value       = aws_secretsmanager_secret.database_credentials.arn
}
