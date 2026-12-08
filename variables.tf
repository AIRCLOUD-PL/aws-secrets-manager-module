# AWS Secrets Manager Module Variables

variable "secrets" {
  description = <<-EOT
    Map of secrets to create, keyed by a logical secret name (used only inside this
    module, not as the AWS secret name itself).

    Each entry supports:
      - name: the actual AWS Secrets Manager secret name (required).
      - description: human-readable description shown in the AWS console.
        Optional, defaults to "".
      - kms_key_id: KMS key ID or ARN used to encrypt the secret. Optional,
        defaults to null, in which case AWS Secrets Manager uses its own
        AWS-managed key (aws/secretsmanager) at no extra cost but with less
        control over the key policy and audit trail.
      - recovery_window_in_days: number of days AWS Secrets Manager waits
        before permanently deleting the secret after a destroy. Optional,
        defaults to 30. Must be 0 or between 7 and 30. 0 means immediate,
        non-recoverable deletion - useful for disposable dev/test secrets,
        dangerous for anything else, since there is no undo once applied.
      - secret_value: the initial secret value (a string), passed to
        aws_secretsmanager_secret_version.secret_string. Optional, defaults
        to null. This value is wrapped in sensitive() before it reaches the
        resource argument (main.tf), and the aws_secretsmanager_secret_version
        resource schema itself also marks secret_string as sensitive, so
        Terraform never prints it in plan/apply output. NOTE: var.secrets as
        a whole is intentionally NOT declared `sensitive = true` at the
        variable block level - Terraform forbids sensitive values in a
        for_each argument, and this module's core design is a single
        for_each over var.secrets. Marking the whole variable sensitive
        would break that. Sensitivity is applied narrowly, at the one place
        secret_value is actually used, instead. When secret_value is null,
        this module only creates the secret container (no version), for
        callers who populate the value out-of-band after creation and never
        want it to pass through Terraform state or configuration at all.
      - rotation_lambda_arn: ARN of an existing Lambda function that
        implements the rotation logic for this secret. Optional, defaults to
        null. When set, this module wires up aws_secretsmanager_secret_rotation
        to that Lambda. This module does NOT create the rotation Lambda
        itself - the caller is responsible for its code, permissions and
        resource-based policy allowing Secrets Manager to invoke it.
      - rotation_days: how often (in days) to rotate, via rotation_rules.
        Optional, defaults to 30. Only meaningful when rotation_lambda_arn
        is set.
      - resource_policy_json: a raw IAM resource-policy JSON document (as a
        string) to attach to the secret via aws_secretsmanager_secret_policy.
        Optional, defaults to null. This module does not template or
        generate this document - the caller supplies the complete JSON.
      - tags: additional tags merged with var.tags for this secret. Optional,
        defaults to {}.
  EOT
  type = map(object({
    name                    = string
    description             = optional(string, "")
    kms_key_id              = optional(string, null)
    recovery_window_in_days = optional(number, 30)
    secret_value            = optional(string, null)
    rotation_lambda_arn     = optional(string, null)
    rotation_days           = optional(number, 30)
    resource_policy_json    = optional(string, null)
    tags                    = optional(map(string), {})
  }))

  validation {
    condition     = length(var.secrets) > 0
    error_message = "At least one secret must be specified in var.secrets."
  }

  validation {
    condition = alltrue([
      for secret_key, secret in var.secrets :
      secret.recovery_window_in_days == 0 || (secret.recovery_window_in_days >= 7 && secret.recovery_window_in_days <= 30)
    ])
    error_message = "recovery_window_in_days must be 0 (immediate deletion) or between 7 and 30 (AWS Secrets Manager limits)."
  }

  validation {
    condition = alltrue([
      for secret_key, secret in var.secrets : length(trimspace(secret.name)) > 0
    ])
    error_message = "Every secret must declare a non-empty name."
  }
}

variable "tags" {
  description = "Tags applied to every resource created by this module, merged with each secret's own tags."
  type        = map(string)
  default     = {}
}
