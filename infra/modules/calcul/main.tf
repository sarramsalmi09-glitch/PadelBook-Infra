resource "aws_instance" "app_1" {
  ami                    = "ami-0c7217cdde317cfec"
  instance_type          = "t3.micro"
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.sg_app_id]

  user_data = <<-EOF
    #!/bin/bash
    yum update -y
    yum install -y nginx
    systemctl start nginx
    systemctl enable nginx
    echo "<h1>PadelBook - Instance privee operationnelle</h1>" > /usr/share/nginx/html/index.html
  EOF

  tags = { Name = "padelbook-app-1" }
}