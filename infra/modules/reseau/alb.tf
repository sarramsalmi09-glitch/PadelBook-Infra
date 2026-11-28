# 1. Le Load Balancer (Le chef d'orchestre)
resource "aws_lb" "app" {
  name               = "padelbook-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = [aws_subnet.public_a.id, aws_subnet.public_b.id]

  tags = { Name = "padelbook-alb" }
}

# 2. Le groupe cible (où l'ALB envoie le trafic)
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

# 3. Le listener (écoute sur le port 80 et redirige vers le groupe cible)
resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.app.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# 4. Le Launch Template (le modele des serveurs)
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
  monitoring {
    enabled = true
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
    for i in $(seq 1 20); do dnf install -y nginx mariadb105 && break || sleep 15; done

    TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
    IID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
    AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

    echo "<h1>PadelBook</h1><p>Instance : $IID</p><p>Zone : $AZ</p>" > /usr/share/nginx/html/index.html
    echo 'location = /health { default_type text/plain; return 200 "ok"; }' > /etc/nginx/default.d/health.conf
    systemctl enable --now nginx
    
    # --- L6 : envoyer les journaux nginx dans CloudWatch Logs ---
    for i in $(seq 1 20); do dnf install -y amazon-cloudwatch-agent && break || sleep 15; done
    cat > /opt/aws/amazon-cloudwatch-agent/etc/config.json <<'JSON'
    {
      "logs": {
        "logs_collected": {
          "files": {
            "collect_list": [
              {"file_path": "/var/log/nginx/access.log", "log_group_name": "/padelbook/nginx", "log_stream_name": "{instance_id}/access"},
              {"file_path": "/var/log/nginx/error.log", "log_group_name": "/padelbook/nginx", "log_stream_name": "{instance_id}/error"}
            ]
          }
        }
      }
    }
    JSON
    /opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json
        echo "PADELBOOK-L4-OK nginx installe via NAT, $IID, $AZ, $(date -u +%FT%TZ)" | tee /dev/console

    # --- L5 : lire le secret et se connecter a la base ---
    set +x
    install -d -m 700 /etc/padelbook
    for i in $(seq 1 80); do
      aws s3 cp "s3://${var.secrets_bucket}/${var.secrets_key}" /etc/padelbook/db.env --region us-east-1 && break || sleep 15
    done
    chmod 600 /etc/padelbook/db.env
    set -a; . /etc/padelbook/db.env; set +a

    for i in $(seq 1 80); do
      MYSQL_PWD="$DB_PASSWORD" mysql -h "$DB_HOST" -u "$DB_USER" -e "SELECT 1" "$DB_NAME" && break || sleep 15
    done

    MYSQL_PWD="$DB_PASSWORD" mysql -h "$DB_HOST" -u "$DB_USER" "$DB_NAME" <<'SQL'
    CREATE TABLE IF NOT EXISTS courts (
      id INT PRIMARY KEY,
      nom VARCHAR(50) NOT NULL,
      actif TINYINT(1) NOT NULL DEFAULT 1
    );
    CREATE TABLE IF NOT EXISTS bookings (
      id INT AUTO_INCREMENT PRIMARY KEY,
      court_id INT NOT NULL,
      date_reservation DATE NOT NULL,
      heure_debut TIME NOT NULL,
      nom_joueur VARCHAR(100) NOT NULL,
      cree_le TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      FOREIGN KEY (court_id) REFERENCES courts(id),
      UNIQUE (court_id, date_reservation, heure_debut)
    );
    INSERT IGNORE INTO courts (id, nom, actif) VALUES
      (1,'Terrain 1',1),(2,'Terrain 2',1),(3,'Terrain 3',1),(4,'Terrain 4',1);
    SQL

    NB=$(MYSQL_PWD="$DB_PASSWORD" mysql -N -B -h "$DB_HOST" -u "$DB_USER" "$DB_NAME" -e "SELECT COUNT(*) FROM courts")
    set -x
    echo "PADELBOOK-L5-OK base connectee, terrains=$NB, $(date -u +%FT%TZ)" | tee /dev/console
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

# 5. L'Auto Scaling Group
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

  tag {
    key                 = "Name"
    value               = "padelbook-app-asg"
    propagate_at_launch = true
  }

  depends_on = [aws_route.private_nat, aws_cloudwatch_log_group.nginx]
} # 6. La politique de scaling CPU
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
# Groupe de journaux CloudWatch pour nginx (cree AVANT les serveurs)
resource "aws_cloudwatch_log_group" "nginx" {
  name              = "/padelbook/nginx"
  retention_in_days = 7
}
