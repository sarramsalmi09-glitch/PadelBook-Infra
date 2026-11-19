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
  name                 = "padelbook-tg"
  port                 = 80
  protocol             = "HTTP"
  vpc_id               = aws_vpc.main.id
  deregistration_delay = 30

  health_check {
    path                = "/health"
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

# Le Launch Template (le modele des serveurs de l'Auto Scaling Group)
resource "aws_launch_template" "app" {
  name_prefix            = "padelbook-lt-"
  image_id               = data.aws_ami.amazon_linux_2023.id
  instance_type          = "t3.micro"
  key_name               = var.key_name
  vpc_security_group_ids = [aws_security_group.app.id]

  iam_instance_profile {
    name = "LabInstanceProfile"
  }

  credit_specification {
    cpu_credits = "standard"
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  block_device_mappings {
    device_name = "/dev/xvda"
    ebs {
      volume_type           = "gp3"
      volume_size           = 8
      encrypted             = true
      delete_on_termination = true
    }
  }

  user_data = base64encode(<<-EOT
    #!/bin/bash
    set -euxo pipefail

    # Necessite la sortie Internet par la NAT. On reessaie : la NAT peut etre en retard.
    for i in $(seq 1 20); do dnf install -y nginx && break || sleep 15; done

    # Identite de cette instance (IMDSv2) : pour voir la repartition de charge
    TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
    IID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
    AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

    echo "<h1>PadelBook</h1><p>Instance : $IID</p><p>Zone : $AZ</p>" > /usr/share/nginx/html/index.html
    echo 'location = /health { default_type text/plain; return 200 "ok"; }' > /etc/nginx/default.d/health.conf
    systemctl enable --now nginx
    echo "PADELBOOK-L4-OK nginx installe via NAT, $IID, $AZ, $(date -u +%FT%TZ)" | tee /dev/console
  EOT
  )

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "padelbook-app-asg" })
  }

  tag_specifications {
    resource_type = "volume"
    tags          = var.tags
  }

  update_default_version = true

  lifecycle {
    create_before_destroy = true
  }
}
# L'Auto Scaling Group : garde 2 serveurs en vie (un par zone) et les remplace en cas de panne
resource "aws_autoscaling_group" "app" {
  name             = "padelbook-asg"
  min_size         = 2
  max_size         = 3
  desired_capacity = 2

  vpc_zone_identifier = [aws_subnet.private_app_a.id, aws_subnet.private_app_b.id]
  target_group_arns   = [aws_lb_target_group.app.arn]

  health_check_type         = "ELB"
  health_check_grace_period = 300
  wait_for_capacity_timeout = "10m"

  launch_template {
    id      = aws_launch_template.app.id
    version = aws_launch_template.app.latest_version
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
  }

  tag {
    key                 = "Name"
    value               = "padelbook-app-asg"
    propagate_at_launch = true
  }

  depends_on = [aws_route.private_nat]
}

# Ajoute un serveur quand le CPU moyen dépasse 60 %
resource "aws_autoscaling_policy" "cpu" {
  name                   = "padelbook-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 60
  }
}