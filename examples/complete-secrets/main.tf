# Complete example: multiple secrets covering a custom KMS key, immediate
# (non-recoverable) deletion for disposable dev/test secrets, a
# container-only secret with no initial value, and rotation wired to an
# existing Lambda.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region = "eu-west-1"
}

module "example" {
  source = "../.."

  secrets = {
    # Encrypted with a customer-managed KMS key instead of the AWS-managed
    # default, and carries a resource policy restricting who can read it.
    customer-db-credentials = {
      name       = "prod/customer-db/credentials"
      kms_key_id = "arn:aws:kms:eu-west-1:123456789012:key/00000000-0000-0000-0000-000000000000"

      # Placeholder only - never commit a real value here.
      secret_value = "CHANGE_ME_do_not_use_in_production"

      resource_policy_json = jsonencode({
        Version = "2012-10-17"
        Statement = [
          {
            Sid       = "AllowReadFromAppRole"
            Effect    = "Allow"
            Principal = { AWS = "arn:aws:iam::123456789012:role/example-app-role" }
            Action    = "secretsmanager:GetSecretValue"
            Resource  = "*"
          }
        ]
      })
    }

    # recovery_window_in_days = 0 means immediate, non-recoverable deletion
    # on destroy - no 7-30 day grace period to undo it. Only use this for
    # disposable dev/test secrets you are happy to lose; for anything else
    # keep the default (or an explicit 7-30 day) recovery window.
    ephemeral-test-token = {
      name                    = "dev/ephemeral-test-token"
      recovery_window_in_days = 0
      secret_value            = "CHANGE_ME_do_not_use_in_production"
    }

    # Container-only: no secret_value, so this module creates the secret
    # but no aws_secretsmanager_secret_version. Useful when the real value
    # is populated out-of-band (console, CLI, a separate pipeline) and
    # should never pass through Terraform state or configuration.
    third-party-oauth-token = {
      name = "integrations/third-party/oauth-token"
    }

    # Rotation wired to an existing Lambda function. This module does not
    # create the Lambda - it must already exist, with its own rotation
    # logic and the resource-based policy allowing Secrets Manager to
    # invoke it.
    scheduled-db-password = {
      name                = "prod/scheduled-db/password"
      secret_value        = "CHANGE_ME_do_not_use_in_production"
      rotation_lambda_arn = "arn:aws:lambda:eu-west-1:123456789012:function:example-rotate-secret"
      rotation_days       = 14
    }
  }

  tags = {
    ManagedBy = "terraform"
    Example   = "complete-secrets"
  }
}
