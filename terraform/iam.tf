data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "pipeline_role" {
  name = "${var.project_name}-pipeline-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

data "aws_iam_policy_document" "ssm_read" {
  statement {
    actions = [
      "ssm:GetParameter",
      "ssm:GetParameters",
      "ssm:GetParametersByPath",
    ]
    resources = [
      "arn:aws:ssm:${var.aws_region}:*:parameter/${var.project_name}/pipeline/*"
    ]
  }

  statement {
    actions   = ["kms:Decrypt"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "pipeline_ssm_read" {
  name   = "${var.project_name}-pipeline-ssm-read"
  role   = aws_iam_role.pipeline_role.id
  policy = data.aws_iam_policy_document.ssm_read.json
}

data "aws_iam_policy_document" "s3_write" {
  statement {
    actions = [
      "s3:PutObject",
      "s3:GetObject",
      "s3:ListBucket",
    ]
    resources = [
      aws_s3_bucket.data.arn,
      "${aws_s3_bucket.data.arn}/*"
    ]
  }
}

resource "aws_iam_role_policy" "pipeline_s3_write" {
  name = "${var.project_name}-pipeline-s3-write"
  role = aws_iam_role.pipeline_role.id
  policy = data.aws_iam_policy_document.s3_write.json
}

resource "aws_iam_instance_profile" "pipeline_profile" {
  name = "${var.project_name}-pipeline-profile"
  role = aws_iam_role.pipeline_role.name
}