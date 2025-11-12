resource "aws_launch_template" "webapp" {
  name          = "csye6225_asg"
  image_id      = var.ami_id
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  iam_instance_profile {
    name = aws_iam_instance_profile.webapp_profile.name
  }

  network_interfaces {
    associate_public_ip_address = true
    security_groups             = [aws_security_group.application.id]
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh", {
    db_host       = aws_db_instance.csye6225.address
    db_port       = aws_db_instance.csye6225.port
    db_name       = aws_db_instance.csye6225.db_name
    db_user       = aws_db_instance.csye6225.username
    secret_name   = aws_secretsmanager_secret.db_password.name
    s3_bucket     = aws_s3_bucket.images.bucket
    aws_region    = var.aws_region
    app_port      = var.app_port
    app_user      = var.app_user
    app_group     = var.app_group
    sns_topic_arn = aws_sns_topic.user_verification.arn
    domain_name   = var.domain_name
  }))

  block_device_mappings {
    device_name = "/dev/sda1"

    ebs {
      volume_size           = 25
      volume_type           = "gp3"
      delete_on_termination = true
      encrypted             = true
      kms_key_id            = aws_kms_key.ebs.arn
    }
  }

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name        = "${local.resource_prefix}-webapp-asg-instance"
      Environment = var.environment
    }
  }

  depends_on = [
    aws_db_instance.csye6225,
    aws_s3_bucket.images
  ]
}

resource "aws_autoscaling_group" "webapp" {
  name                      = "${local.resource_prefix}-asg"
  vpc_zone_identifier       = aws_subnet.public[*].id
  target_group_arns         = [aws_lb_target_group.webapp.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300

  min_size         = 3
  max_size         = 5
  desired_capacity = 3
  default_cooldown = 60

  launch_template {
    id      = aws_launch_template.webapp.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${local.resource_prefix}-webapp-asg"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }

  depends_on = [
    aws_lb.webapp,
    aws_lb_target_group.webapp
  ]
}

resource "aws_autoscaling_policy" "scale_up" {
  name                   = "${local.resource_prefix}-scale-up"
  scaling_adjustment     = 1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 60
  autoscaling_group_name = aws_autoscaling_group.webapp.name
}

resource "aws_autoscaling_policy" "scale_down" {
  name                   = "${local.resource_prefix}-scale-down"
  scaling_adjustment     = -1
  adjustment_type        = "ChangeInCapacity"
  cooldown               = 60
  autoscaling_group_name = aws_autoscaling_group.webapp.name
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = "${local.resource_prefix}-cpu-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 5

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_up.arn]

  tags = {
    Name        = "${local.resource_prefix}-cpu-high-alarm"
    Environment = var.environment
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_low" {
  alarm_name          = "${local.resource_prefix}-cpu-low"
  comparison_operator = "LessThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 60
  statistic           = "Average"
  threshold           = 3

  dimensions = {
    AutoScalingGroupName = aws_autoscaling_group.webapp.name
  }

  alarm_actions = [aws_autoscaling_policy.scale_down.arn]

  tags = {
    Name        = "${local.resource_prefix}-cpu-low-alarm"
    Environment = var.environment
  }
}

output "autoscaling_group_name" {
  value       = aws_autoscaling_group.webapp.name
  description = "Name of the Auto Scaling Group"
}

output "launch_template_id" {
  value       = aws_launch_template.webapp.id
  description = "ID of the Launch Template"
}