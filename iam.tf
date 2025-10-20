data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"
    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
    actions = ["sts:AssumeRole"]
  }
}

resource "aws_iam_role" "webapp_role" {
  name               = "${var.vpc_name}-${var.environment}-webapp-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

data "aws_iam_policy_document" "s3_images_access" {
  statement {
    effect = "Allow"
    actions = [
      "s3:ListBucket"
    ]
    resources = [
      aws_s3_bucket.images.arn
    ]
  }

  statement {
    effect = "Allow"
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:DeleteObject"
    ]
    resources = [
      "${aws_s3_bucket.images.arn}/*"
    ]
  }
}

resource "aws_iam_policy" "s3_images_policy" {
  name        = "${var.vpc_name}-${var.environment}-s3-images-policy"
  description = "EC2 can list bucket and put/get/delete objects only in images bucket"
  policy      = data.aws_iam_policy_document.s3_images_access.json
}

resource "aws_iam_role_policy_attachment" "attach_s3_images" {
  role       = aws_iam_role.webapp_role.name
  policy_arn = aws_iam_policy.s3_images_policy.arn
}

resource "aws_iam_instance_profile" "webapp_profile" {
  name = "${var.vpc_name}-${var.environment}-webapp-profile"
  role = aws_iam_role.webapp_role.name
}
