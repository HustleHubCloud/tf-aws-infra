resource "aws_iam_role" "webapp_role" {
  name = "${local.resource_prefix}-webapp-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-webapp-role"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "s3_access_policy" {
  name        = "${local.resource_prefix}-s3-access-policy"
  description = "Policy for EC2 to access S3 bucket for image storage"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.images.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.images.arn
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-s3-access-policy"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "cloudwatch_policy" {
  name        = "${local.resource_prefix}-cloudwatch-policy"
  description = "Policy for EC2 to publish logs and metrics to CloudWatch"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudwatch:PutMetricData"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = [
          "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:csye6225-webapp",
          "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:csye6225-webapp:*"
        ]
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-cloudwatch-policy"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "sns_publish_policy" {
  name        = "${local.resource_prefix}-sns-publish-policy"
  description = "Policy for EC2 to publish messages to SNS topic"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sns:Publish"
        ]
        Resource = aws_sns_topic.user_verification.arn
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-sns-publish-policy"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "secrets_access_policy" {
  name        = "${local.resource_prefix}-secrets-access-policy"
  description = "Policy for EC2 to read database password from Secrets Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = aws_secretsmanager_secret.db_password.arn
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-secrets-access-policy"
    Environment = var.environment
  }
}

resource "aws_iam_role_policy_attachment" "webapp_s3_access" {
  role       = aws_iam_role.webapp_role.name
  policy_arn = aws_iam_policy.s3_access_policy.arn
}

resource "aws_iam_role_policy_attachment" "webapp_cloudwatch_access" {
  role       = aws_iam_role.webapp_role.name
  policy_arn = aws_iam_policy.cloudwatch_policy.arn
}

resource "aws_iam_role_policy_attachment" "webapp_sns_publish" {
  role       = aws_iam_role.webapp_role.name
  policy_arn = aws_iam_policy.sns_publish_policy.arn
}

resource "aws_iam_role_policy_attachment" "webapp_secrets_access" {
  role       = aws_iam_role.webapp_role.name
  policy_arn = aws_iam_policy.secrets_access_policy.arn
}

resource "aws_iam_instance_profile" "webapp_profile" {
  name = "${local.resource_prefix}-webapp-profile"
  role = aws_iam_role.webapp_role.name

  tags = {
    Name        = "${local.resource_prefix}-webapp-profile"
    Environment = var.environment
  }
}

data "aws_caller_identity" "current" {}

output "iam_role_arn" {
  value       = aws_iam_role.webapp_role.arn
  description = "ARN of the IAM role"
}

output "iam_instance_profile_name" {
  value       = aws_iam_instance_profile.webapp_profile.name
  description = "Name of the IAM instance profile"
}

output "cloudwatch_policy_arn" {
  value       = aws_iam_policy.cloudwatch_policy.arn
  description = "ARN of the CloudWatch policy"
}