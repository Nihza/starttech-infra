
output "runner_instance_id" {
  description = "EC2 instance ID of the GitHub Actions runner"
  value       = aws_instance.runner.id
}

output "runner_private_ip" {
  description = "Private IP address of the GitHub Actions runner"
  value       = aws_instance.runner.private_ip
}

output "runner_security_group_id" {
  description = "Security group ID of the GitHub Actions runner"
  value       = aws_security_group.runner.id
}

output "runner_subnet_id" {
  description = "Private subnet where the GitHub Actions runner is deployed"
  value       = aws_instance.runner.subnet_id
}