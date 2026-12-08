# AWS Secrets Manager Module
# Creates Secrets Manager secrets from a map, with an optional initial
# version, optional KMS encryption, optional resource policy, and optional
# rotation wired to a caller-supplied Lambda ARN. This module never
# generates or outputs a secret value - only containers, metadata and ARNs.

locals {
  # Secrets that define an initial value: these get a
  # aws_secretsmanager_secret_version in addition to the container.
  secrets_with_value = {
    for secret_key, secret in var.secrets : secret_key => secret
    if secret.secret_value != null
  }

  # Secrets that supply an existing rotation Lambda ARN: these get a
  # aws_secretsmanager_secret_rotation wired up. This module does not create
  # the rotation Lambda itself - only the wiring to an existing one.
  secrets_with_rotation = {
    for secret_key, secret in var.secrets : secret_key => secret
    if secret.rotation_lambda_arn != null
  }

  # Secrets that supply a raw resource-policy document: these get a
  # aws_secretsmanager_secret_policy. The module does not template or
  # validate this document - it is passed through as-is.
  secrets_with_policy = {
    for secret_key, secret in var.secrets : secret_key => secret
    if secret.resource_policy_json != null
  }
}

# ===================================================================
# SECRET CONTAINERS
# ===================================================================

resource "aws_secretsmanager_secret" "this" {
  for_each = var.secrets

  name                    = each.value.name
  description             = each.value.description
  kms_key_id              = each.value.kms_key_id
  recovery_window_in_days = each.value.recovery_window_in_days

  tags = merge(var.tags, each.value.tags)
}

# ===================================================================
# INITIAL SECRET VERSIONS
#
# Only created for secrets that define secret_value. secret_value is
# wrapped in sensitive() here - on top of the aws_secretsmanager_secret_version
# resource schema already marking secret_string as sensitive - so Terraform
# never prints the value in plan/apply output. var.secrets itself is
# deliberately NOT declared sensitive at the variable block level, because
# Terraform forbids sensitive values in a for_each argument and this module's
# resources are for_each over var.secrets; see variables.tf for the full
# reasoning.
# ===================================================================

resource "aws_secretsmanager_secret_version" "this" {
  for_each = local.secrets_with_value

  secret_id     = aws_secretsmanager_secret.this[each.key].id
  secret_string = sensitive(each.value.secret_value)
}

# ===================================================================
# ROTATION (wiring only - this module does not create the rotation Lambda)
#
# aws_secretsmanager_secret_rotation requires a pre-existing Lambda function
# that implements the actual rotation logic. The caller is responsible for
# that Lambda's code, permissions and resource-based policy allowing Secrets
# Manager to invoke it; this module only wires rotation_lambda_arn and the
# rotation schedule to the secret.
# ===================================================================

resource "aws_secretsmanager_secret_rotation" "this" {
  for_each = local.secrets_with_rotation

  secret_id           = aws_secretsmanager_secret.this[each.key].id
  rotation_lambda_arn = each.value.rotation_lambda_arn

  rotation_rules {
    automatically_after_days = each.value.rotation_days
  }
}

# ===================================================================
# RESOURCE POLICY (caller-supplied JSON, passed through as-is)
# ===================================================================

resource "aws_secretsmanager_secret_policy" "this" {
  for_each = local.secrets_with_policy

  secret_arn = aws_secretsmanager_secret.this[each.key].arn
  policy     = each.value.resource_policy_json
}
