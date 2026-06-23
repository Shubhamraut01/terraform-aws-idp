# ---- OUTPUTS --------------------------------------------------------------

output "endpoint" {
  description = "Connection endpoint (host:port) of the database."
  value       = aws_db_instance.this.endpoint
}

output "address" {
  description = "Hostname of the database."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Port the database listens on."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Name of the initial database."
  value       = aws_db_instance.this.db_name
}

output "security_group_id" {
  description = "Security group controlling access to the database."
  value       = aws_security_group.this.id
}

output "credentials_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the DB credentials."
  value       = aws_secretsmanager_secret.db.arn
}
