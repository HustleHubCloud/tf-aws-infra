resource "aws_iam_role" "lambda_role" {
  name = "${local.resource_prefix}-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-lambda-role"
    Environment = var.environment
  }
}

resource "aws_iam_policy" "lambda_policy" {
  name        = "${local.resource_prefix}-lambda-policy"
  description = "Policy for Lambda to access DynamoDB and Secrets Manager"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/*"
      },
      {
        Effect = "Allow"
        Action = [
          "dynamodb:PutItem",
          "dynamodb:GetItem",
          "dynamodb:Query"
        ]
        Resource = "arn:aws:dynamodb:${var.aws_region}:${data.aws_caller_identity.current.account_id}:table/${local.resource_prefix}-email-tracking"
      },
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue",
          "secretsmanager:DescribeSecret"
        ]
        Resource = [
          aws_secretsmanager_secret.sendgrid_api_key.arn
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = [
          aws_kms_key.secrets.arn
        ]
      }
    ]
  })

  tags = {
    Name        = "${local.resource_prefix}-lambda-policy"
    Environment = var.environment
  }
}

resource "aws_iam_role_policy_attachment" "lambda_policy_attach" {
  role       = aws_iam_role.lambda_role.name
  policy_arn = aws_iam_policy.lambda_policy.arn
}

resource "aws_sns_topic_subscription" "lambda" {
  topic_arn = aws_sns_topic.user_verification.arn
  protocol  = "lambda"
  endpoint  = aws_lambda_function.email_verification.arn
}

resource "aws_lambda_permission" "sns" {
  statement_id  = "AllowExecutionFromSNS"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.email_verification.function_name
  principal     = "sns.amazonaws.com"
  source_arn    = aws_sns_topic.user_verification.arn
}

resource "null_resource" "lambda_placeholder" {
  provisioner "local-exec" {
    command = <<EOF
      echo 'exports.handler = async (event) => { console.log("Placeholder Lambda"); return { statusCode: 200 }; };' > placeholder_index.js
      zip lambda_placeholder.zip placeholder_index.js
      rm placeholder_index.js
    EOF
  }

  triggers = {
    always_run = timestamp()
  }
}

resource "aws_lambda_function" "email_verification" {
  filename      = "lambda_placeholder.zip"
  function_name = "${local.resource_prefix}-email-verification"
  role          = aws_iam_role.lambda_role.arn
  handler       = "index.handler"
  runtime       = "nodejs20.x"
  timeout       = 30
  memory_size   = 256

  environment {
    variables = {
      DYNAMODB_TABLE       = aws_dynamodb_table.email_tracking.name
      SENDGRID_SECRET_NAME = aws_secretsmanager_secret.sendgrid_api_key.name
      FROM_EMAIL           = var.sendgrid_from_email
      DOMAIN               = var.domain_name
    }
  }

  depends_on = [
    null_resource.lambda_placeholder,
    aws_iam_role_policy_attachment.lambda_policy_attach
  ]

  tags = {
    Name        = "${local.resource_prefix}-email-verification"
    Environment = var.environment
  }

  lifecycle {
    ignore_changes = [
      filename,
      source_code_hash,
      last_modified
    ]
  }
}

resource "aws_dynamodb_table" "email_tracking" {
  name         = "${local.resource_prefix}-email-tracking"
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "email"
  range_key    = "timestamp"

  attribute {
    name = "email"
    type = "S"
  }

  attribute {
    name = "timestamp"
    type = "N"
  }

  ttl {
    attribute_name = "ttl"
    enabled        = true
  }

  tags = {
    Name        = "${local.resource_prefix}-email-tracking"
    Environment = var.environment
  }
}

output "lambda_function_arn" {
  value       = aws_lambda_function.email_verification.arn
  description = "ARN of the Lambda function"
}

output "lambda_function_name" {
  value       = aws_lambda_function.email_verification.function_name
  description = "Name of the Lambda function"
}

output "lambda_role_arn" {
  value       = aws_iam_role.lambda_role.arn
  description = "ARN of the Lambda IAM role"
}

output "dynamodb_table_name" {
  value       = aws_dynamodb_table.email_tracking.name
  description = "Name of the DynamoDB table for email tracking"
}