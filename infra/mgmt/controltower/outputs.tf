output "registered_ous" {
  description = "OU name to enabled-baseline ARN."
  value       = { for k, b in aws_controltower_baseline.ou : k => b.arn }
}
