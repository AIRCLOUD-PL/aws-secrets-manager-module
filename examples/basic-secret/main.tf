# Basic example: one secret with an initial placeholder value, default
# recovery window, no KMS key and no rotation.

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
    app-api-key = {
      name = "app/api-key"

      # Placeholder only - never commit a real value here. In practice this
      # comes from a variable, a secrets pipeline, or is left null (see the
      # complete-secrets example) so the real value never passes through
      # version control.
      secret_value = "CHANGE_ME_do_not_use_in_production"
    }
  }

  tags = {
    ManagedBy = "terraform"
  }
}
