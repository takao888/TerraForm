# Existing Infrastructure Outputs
output "existing_vpc_id" {
  description = "ID of the existing VPC"
  value       = data.aws_vpc.existing.id
}

output "existing_vpc_cidr" {
  description = "CIDR block of the existing VPC"
  value       = data.aws_vpc.existing.cidr_block
}

output "existing_private_subnet_ids" {
  description = "IDs of the existing private subnets"
  value       = data.aws_subnets.existing_private.ids
}

output "existing_public_subnet_ids" {
  description = "IDs of the existing public subnets"
  value       = data.aws_subnets.existing_public.ids
}

# EC2 Instance Outputs
output "started_instance_ids" {
  description = "IDs of the started EC2 instances"
  value       = aws_ec2_instance_state.start_instances[*].instance_id
}

output "instance_details" {
  description = "Details of the existing instances"
  value = {
    for i, instance in data.aws_instance.existing : instance.id => {
      instance_type        = instance.instance_type
      availability_zone    = instance.availability_zone
      subnet_id           = instance.subnet_id
      private_ip          = instance.private_ip
      public_ip           = instance.public_ip
      security_groups     = instance.security_groups
      state               = instance.instance_state
    }
  }
}

# Lambda Function Outputs
output "lambda_function_arns" {
  description = "ARNs of the Lambda functions"
  value       = { for name, func in aws_lambda_function.main : name => func.arn }
}

output "lambda_function_names" {
  description = "Names of the Lambda functions"
  value       = { for name, func in aws_lambda_function.main : name => func.function_name }
}

output "lambda_function_invoke_arns" {
  description = "Invoke ARNs of the Lambda functions"
  value       = { for name, func in aws_lambda_function.main : name => func.invoke_arn }
}

# Step Functions Outputs
output "step_function_arn" {
  description = "ARN of the Step Function state machine"
  value       = aws_sfn_state_machine.main.arn
}

output "step_function_name" {
  description = "Name of the Step Function state machine"
  value       = aws_sfn_state_machine.main.name
}

output "step_function_definition" {
  description = "Definition of the Step Function state machine"
  value       = aws_sfn_state_machine.main.definition
}