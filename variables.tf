# General Configuration
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-northeast-1"
}

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
  default     = "existing-vpc-project"
}

variable "default_tags" {
  description = "Default tags to be applied to all resources"
  type        = map(string)
  default = {
    Project   = "existing-vpc-project"
    ManagedBy = "terraform"
  }
}

# Existing Infrastructure
variable "existing_vpc_id" {
  description = "Existing VPC ID to use"
  type        = string
  validation {
    condition     = can(regex("^vpc-", var.existing_vpc_id))
    error_message = "VPC ID must start with 'vpc-'."
  }
}

variable "existing_instance_ids" {
  description = "List of existing EC2 instance IDs to start"
  type        = list(string)
  default     = []
  validation {
    condition = alltrue([
      for id in var.existing_instance_ids : can(regex("^i-", id))
    ])
    error_message = "All instance IDs must start with 'i-'."
  }
}

# Lambda Functions Configuration
variable "lambda_functions" {
  description = "List of Lambda functions to create"
  type = list(object({
    name        = string
    runtime     = string
    handler     = string
    timeout     = number
    memory_size = number
    description = string
    vpc_access  = bool
    environment_variables = map(string)
  }))
  default = [
    {
      name        = "data-processor"
      runtime     = "python3.11"
      handler     = "lambda_function.lambda_handler"
      timeout     = 60
      memory_size = 256
      description = "Data processing Lambda function"
      vpc_access  = false
      environment_variables = {
        ENV       = "prod"
        LOG_LEVEL = "INFO"
      }
    },
    {
      name        = "notification-sender"
      runtime     = "python3.11"
      handler     = "lambda_function.lambda_handler"
      timeout     = 30
      memory_size = 128
      description = "Notification Lambda function"
      vpc_access  = false
      environment_variables = {
        ENV       = "prod"
        LOG_LEVEL = "INFO"
      }
    }
  ]
}