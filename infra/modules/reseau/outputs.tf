output "vpc_id" { value = aws_vpc.main.id }
output "private_app_subnet_a_id" { value = aws_subnet.private_app_a.id }
output "sg_app_id" { value = aws_security_group.app.id }
output "nat_public_ip" { value = aws_instance.nat.public_ip }