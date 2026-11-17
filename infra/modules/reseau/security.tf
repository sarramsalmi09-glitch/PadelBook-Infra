# 1. ALB (Accessible par tout le monde)
resource "aws_security_group" "alb" {
  name        = "padelbook-sg-alb"
  description = "ALB - point d entree Internet"
  vpc_id      = aws_vpc.main.id
  
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # Tout le monde peut voir le site
  }
  
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
  
  tags = { Name = "sg-alb" }
}

# 2. APP (Machines privées)
resource "aws_security_group" "app" {
  name        = "padelbook-sg-app"
  description = "Instances applicatives"
  vpc_id      = aws_vpc.main.id
  
  # HTTP depuis l'ALB
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  
  # SSH depuis la NAT (pour l'administration)
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.nat.id]
  }
  
  # Sortie vers Internet via la NAT
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] 
  }
  
  tags = { Name = "sg-app" }
}

# 3. DB (Base de données)
resource "aws_security_group" "db" {
  name        = "padelbook-sg-db"
  description = "Base de donnees RDS"
  vpc_id      = aws_vpc.main.id
  
  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app.id]
  }
  
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "sg-db" }
}

# 4. NAT (La correction de la Phase 1)
resource "aws_security_group" "nat" {
  name        = "padelbook-sg-nat"
  description = "NAT instance - SSH depuis IPs admin, trafic interne VPC"
  vpc_id      = aws_vpc.main.id
  
  # Accepter TOUT le trafic venant du VPC (indispensable pour la NAT)
  ingress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [aws_vpc.main.cidr_block] 
  }

  # SSH depuis ton IP uniquement
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = var.admin_cidrs 
  }
  
  # Sortie vers Internet
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] 
  }
  
  tags = { Name = "sg-nat" }
}