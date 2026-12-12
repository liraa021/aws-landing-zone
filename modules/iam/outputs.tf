# IAM Module Outputs

output "permission_boundary_arn" {
  description = "ARN da Permission Boundary"
  value       = aws_iam_policy.permission_boundary.arn
}

output "permission_boundary_name" {
  description = "Nome da Permission Boundary"
  value       = aws_iam_policy.permission_boundary.name
}

output "terraform_execution_role_arn" {
  description = "ARN da Role Terraform Execution"
  value       = aws_iam_role.terraform_execution.arn
}

output "terraform_execution_role_name" {
  description = "Nome da Role Terraform Execution"
  value       = aws_iam_role.terraform_execution.name
}

output "github_oidc_provider_arn" {
  description = "ARN do GitHub OIDC Provider"
  value       = var.enable_github_oidc ? aws_iam_openid_connect_provider.github[0].arn : ""
}

output "github_actions_role_arn" {
  description = "ARN da Role GitHub Actions"
  value       = var.enable_github_oidc ? aws_iam_role.github_actions[0].arn : ""
}

output "github_actions_role_name" {
  description = "Nome da Role GitHub Actions"
  value       = var.enable_github_oidc ? aws_iam_role.github_actions[0].name : ""
}

output "read_only_role_arn" {
  description = "ARN da Role ReadOnly"
  value       = aws_iam_role.read_only.arn
}

output "read_only_role_name" {
  description = "Nome da Role ReadOnly"
  value       = aws_iam_role.read_only.name
}

output "org_access_analyzer_arn" {
  description = "ARN do Access Analyzer (Organization)"
  value       = var.enable_access_analyzer ? aws_accessanalyzer_analyzer.org[0].arn : ""
}

output "account_access_analyzer_arn" {
  description = "ARN do Access Analyzer (Account)"
  value       = var.enable_access_analyzer ? aws_accessanalyzer_analyzer.account[0].arn : ""
}