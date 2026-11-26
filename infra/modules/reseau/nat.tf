data "aws_ami" "amazon_linux_2023" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_instance" "nat" {
  ami                    = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public_a.id
  vpc_security_group_ids = [aws_security_group.nat.id]

  source_dest_check = false
  key_name          = var.key_name

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euxo pipefail

    echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-nat.conf
    sysctl -p /etc/sysctl.d/99-nat.conf

    for i in $(seq 1 20); do dnf install -y iptables-services && break || sleep 10; done

    INTERFACE=$(ip route show default | awk '{print $5; exit}')

    iptables -t nat -A POSTROUTING -o "$INTERFACE" -j MASQUERADE
    iptables -F FORWARD
    iptables -A FORWARD -j ACCEPT

    service iptables save
    systemctl enable --now iptables
  EOF

  user_data_replace_on_change = true

  tags = { Name = "padelbook-nat-instance" }
}