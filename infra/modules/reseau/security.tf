# 1. ALB (Accessible par tout le monde)
resource "aws_security_group" "alb" {
  name        = "padelbook-sg-alb"
  description = "ALB - point d entree Internet"
  vpc_id      = aws_vpc.main.id
  
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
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
  
  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  
  ingress {
    from_port       = 22
    to_port         = 22
    protocol        = "tcp"
    security_groups = [aws_security_group.nat.id]
  }
  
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

# 4. NAT (La correction de la Phase 1 avec dynamic)
resource "aws_security_group" "nat" {
  name_prefix = "padelbook-sg-nat-"
  description = "NAT instance : trafic du VPC + SSH des membres"
  vpc_id      = aws_vpc.main.id

  ingress {
    description = "Trafic venant du VPC"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = [aws_vpc.main.cidr_block]
  }

  dynamic "ingress" {
    for_each = var.admin_cidrs
    content {
      description = "SSH depuis un membre du groupe"
      from_port   = 22
      to_port     = 22
      protocol    = "tcp"
      cidr_blocks = [ingress.value]
    }
  }

  egress {
    description = "Vers Internet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "sg-nat" }
}