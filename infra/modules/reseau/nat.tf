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
  
  # Obligatoire pour que la NAT fonctionne
  source_dest_check = false

  user_data = <<-EOF
    #!/bin/bash
    # 1. Activer le transfert IP (persistant au redémarrage)
    echo 'net.ipv4.ip_forward = 1' > /etc/sysctl.d/99-nat.conf
    sysctl -p /etc/sysctl.d/99-nat.conf

    # 2. Installer iptables (indisponible par défaut sur AL2023)
    dnf install -y iptables-services
    systemctl enable iptables
    systemctl start iptables

    # 3. Détecter automatiquement l'interface réseau (plus fiable que eth0)
    INTERFACE=$(ip route | grep default | awk '{print $5}' | head -n1)

    # 4. Configurer le MASQUERADE (NAT)
    iptables -t nat -A POSTROUTING -o $INTERFACE -j MASQUERADE
    iptables -F FORWARD
    iptables -A FORWARD -j ACCEPT

    # 5. Sauvegarder les règles
    service iptables save
  EOF

  tags = { Name = "padelbook-nat-instance" }
}