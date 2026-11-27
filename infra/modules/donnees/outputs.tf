output "db_endpoint" { value = aws_db_instance.main.address }
output "db_name" { value = aws_db_instance.main.db_name }
output "db_identifier" { value = aws_db_instance.main.identifier }
output "db_password" {
  value     = random_password.db.result
  sensitive = true
}