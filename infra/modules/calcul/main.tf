data "aws_ami" "al2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

resource "aws_instance" "app_1" {
  ami                    = data.aws_ami.al2023.id
  instance_type          = "t3.micro"
  subnet_id              = var.subnet_id
  vpc_security_group_ids = [var.sg_app_id]
  key_name               = var.key_name

  iam_instance_profile = "LabInstanceProfile"

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  metadata_options {
    http_tokens = "required"
  }

  user_data = <<-EOT
    #!/bin/bash
    set -euxo pipefail
    for i in $(seq 1 20); do dnf install -y nginx && break || sleep 15; done
    echo "<h1>PadelBook - Instance privee operationnelle</h1>" > /usr/share/nginx/html/index.html
    echo "ok" > /usr/share/nginx/html/health
    systemctl enable --now nginx
    echo "PADELBOOK-L3-OK nginx installe via NAT, $(date -u +%FT%TZ)" | tee /dev/console
  EOT

  user_data_replace_on_change = true
  tags                        = { Name = "padelbook-app-1" }
}