# AWS Secrets Manager Module Outputs
#
# Deliberately limited to identifiers (ARNs, names). No output returns a
# secret value, version payload, or anything derived from one - see
# SECURITY.md and the Design notes section of README.md.

output "secret_arns" {
  description = "Map of logical secret name to the created secret's ARN. ARNs are identifiers, not secret material, so this output is not sensitive."
  value = {
    for secret_key, secret in aws_secretsmanager_secret.this : secret_key => secret.arn
  }
}

output "secret_names" {
  description = "Map of logical secret name to the created secret's actual AWS Secrets Manager name."
  value = {
    for secret_key, secret in aws_secretsmanager_secret.this : secret_key => secret.name
  }
}
