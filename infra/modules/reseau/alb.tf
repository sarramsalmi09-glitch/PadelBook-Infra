# Le Load Balancer (Le chef d'orchestre)
resource "aws_lb" "app" {
  name               = "padelbook-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  tags = { Name = "padelbook-alb" }
}

# Le groupe cible (où l'ALB envoie le trafic)
resource "aws_lb_target_group" "app" {
  name     = "padelbook-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 15
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

# Le listener (écoute sur le port 80 et redirige vers le groupe cible)
resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.app.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# Le Launch Template (Le modèle de machine pour l'Auto Scaling)
resource "aws_launch_template" "app" {
  name_prefix   = "padelbook-lt-"
  image_id      = "ami-00f43ee0e98d52529"
  instance_type = "t3.micro"

  vpc_security_group_ids = [aws_security_group.app.id]

  user_data = base64encode(<<-EOF
    #!/bin/bash
    yum update -y
    yum install -y nginx
    systemctl start nginx
    systemctl enable nginx
    echo "<h1>PadelBook - Instance $(hostname)</h1>" > /usr/share/nginx/html/index.html
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags          = { Name = "padelbook-app-asg" }
  }
}