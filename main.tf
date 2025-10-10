# Terraform configuration for existing VPC with EC2 start, Step Functions, and Lambda
terraform {
  required_version = ">= 1.0"
  
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Configure the AWS Provider
provider "aws" {
  region = var.aws_region
  
  default_tags {
    tags = var.default_tags
  }
}

# Data sources for existing infrastructure
data "aws_vpc" "existing" {
  id = var.existing_vpc_id
}

data "aws_subnets" "existing_private" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.existing.id]
  }
  filter {
    name   = "tag:Type"
    values = ["Private"]
  }
}

data "aws_subnets" "existing_public" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.existing.id]
  }
  filter {
    name   = "tag:Type"
    values = ["Public"]
  }
}

data "aws_instance" "existing" {
  count       = length(var.existing_instance_ids)
  instance_id = var.existing_instance_ids[count.index]
}

# EC2 Instance State Management (Start instances)
resource "aws_ec2_instance_state" "start_instances" {
  count       = length(var.existing_instance_ids)
  instance_id = var.existing_instance_ids[count.index]
  state       = "running"

  # タイムアウト設定
  timeouts {
    create = "10m"
    update = "10m"
    delete = "20m"
  }
}

# Lambda execution role
resource "aws_iam_role" "lambda" {
  for_each = { for func in var.lambda_functions : func.name => func }
  
  name = "${var.project_name}-lambda-${each.value.name}-role"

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
    Name = "${var.project_name}-lambda-${each.value.name}-role"
  }
}

# Lambda basic execution policy attachment
resource "aws_iam_role_policy_attachment" "lambda_basic" {
  for_each = { for func in var.lambda_functions : func.name => func }
  
  role       = aws_iam_role.lambda[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole"
}

# Lambda VPC execution policy (if VPC access needed)
resource "aws_iam_role_policy_attachment" "lambda_vpc" {
  for_each = { 
    for func in var.lambda_functions : func.name => func 
    if func.vpc_access
  }
  
  role       = aws_iam_role.lambda[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSLambdaVPCAccessExecutionRole"
}

# CloudWatch Log Groups for Lambda
resource "aws_cloudwatch_log_group" "lambda" {
  for_each = { for func in var.lambda_functions : func.name => func }
  
  name              = "/aws/lambda/${var.project_name}-${each.value.name}"
  retention_in_days = 14

  tags = {
    Name = "${var.project_name}-${each.value.name}-logs"
  }
}

# Lambda deployment packages
data "archive_file" "lambda" {
  for_each = { for func in var.lambda_functions : func.name => func }
  
  type        = "zip"
  output_path = "${path.cwd}/lambda-packages/${each.value.name}.zip"
  
  # カスタムソースディレクトリが存在する場合はそれを使用、なければテンプレートを使用
  source_dir = fileexists("${path.cwd}/lambda-src/${each.value.name}/lambda_function.py") ? "${path.cwd}/lambda-src/${each.value.name}" : null
  
  dynamic "source" {
    # カスタムソースが存在しない場合のみテンプレートを使用
    for_each = fileexists("${path.cwd}/lambda-src/${each.value.name}/lambda_function.py") ? [] : [1]
    content {
      content = templatefile("${path.module}/lambda-template.py", {
        function_name = each.value.name
        description   = each.value.description
      })
      filename = "lambda_function.py"
    }
  }
}

# Security group for Lambda (if VPC access needed)
resource "aws_security_group" "lambda" {
  count = length([for func in var.lambda_functions : func if func.vpc_access]) > 0 ? 1 : 0
  
  name_prefix = "${var.project_name}-lambda-"
  vpc_id      = data.aws_vpc.existing.id

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-lambda-sg"
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Lambda functions
resource "aws_lambda_function" "main" {
  for_each = { for func in var.lambda_functions : func.name => func }

  filename         = data.archive_file.lambda[each.key].output_path
  function_name    = "${var.project_name}-${each.value.name}"
  role            = aws_iam_role.lambda[each.key].arn
  handler         = each.value.handler
  source_code_hash = data.archive_file.lambda[each.key].output_base64sha256
  runtime         = each.value.runtime
  timeout         = each.value.timeout
  memory_size     = each.value.memory_size
  description     = each.value.description

  # VPC configuration (conditional)
  dynamic "vpc_config" {
    for_each = each.value.vpc_access ? [1] : []
    content {
      subnet_ids         = data.aws_subnets.existing_private.ids
      security_group_ids = [aws_security_group.lambda[0].id]
    }
  }

  environment {
    variables = merge(
      each.value.environment_variables,
      {
        PROJECT_NAME = var.project_name
        VPC_ID       = data.aws_vpc.existing.id
      }
    )
  }

  depends_on = [
    aws_iam_role_policy_attachment.lambda_basic,
    aws_cloudwatch_log_group.lambda,
  ]

  tags = {
    Name = "${var.project_name}-${each.value.name}"
  }
}

# Step Functions execution role
resource "aws_iam_role" "step_functions" {
  name = "${var.project_name}-step-functions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "states.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-step-functions-role"
  }
}

# Step Functions Lambda invoke policy
resource "aws_iam_role_policy" "step_functions_lambda" {
  name = "${var.project_name}-step-functions-lambda-policy"
  role = aws_iam_role.step_functions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "lambda:InvokeFunction"
        ]
        Resource = [for func in aws_lambda_function.main : func.arn]
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

# CloudWatch Log Group for Step Functions
resource "aws_cloudwatch_log_group" "step_functions" {
  name              = "/aws/stepfunctions/${var.project_name}-state-machine"
  retention_in_days = 14

  tags = {
    Name = "${var.project_name}-step-functions-logs"
  }
}

# Step Function State Machine
resource "aws_sfn_state_machine" "main" {
  name     = "${var.project_name}-state-machine"
  role_arn = aws_iam_role.step_functions.arn

  # カスタム定義ファイルが存在する場合はそれを使用、なければデフォルトを使用
  definition = templatefile(
    fileexists("${path.module}/step-functions-custom.json") ? "${path.module}/step-functions-custom.json" : "${path.module}/step-functions-definition.json",
    {
      lambda_functions = { for name, func in aws_lambda_function.main : name => func.arn }
    }
  )

  logging_configuration {
    log_destination        = "${aws_cloudwatch_log_group.step_functions.arn}:*"
    include_execution_data = true
    level                  = "ERROR"
  }

  tags = {
    Name = "${var.project_name}-state-machine"
  }

  depends_on = [
    aws_iam_role_policy.step_functions_lambda,
    aws_lambda_function.main
  ]
}