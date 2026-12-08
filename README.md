<p align="center">
  <a href="https://aircloud.com.pl"><img src=".github/assets/banner.png" alt="AIRCLOUD: DevOps, cloud and AI engineering" width="100%"></a>
</p>

# aws-secrets-manager-module

**AWS Secrets Manager Terraform module — parameterised, aws 6.x, CI-validated.**

[![CI](https://github.com/AIRCLOUD-PL/aws-secrets-manager-module/actions/workflows/ci.yml/badge.svg)](https://github.com/AIRCLOUD-PL/aws-secrets-manager-module/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/github/v/release/AIRCLOUD-PL/aws-secrets-manager-module?sort=semver)](https://github.com/AIRCLOUD-PL/aws-secrets-manager-module/releases)

This Terraform module creates AWS Secrets Manager secrets from a map: a container per secret, an optional initial version, optional KMS encryption, an optional resource policy, and optional rotation wired to an existing Lambda function.

## Features

- **Multiple secrets in one call**: a `secrets` map manages any number of Secrets Manager secrets, each with its own settings.
- **Container-only or with an initial value**: `secret_value` is optional. Set it to create an initial `aws_secretsmanager_secret_version` alongside the container; leave it `null` for a container-only secret whose value is populated out-of-band (console, CLI, a separate pipeline) and never passes through Terraform state or configuration.
- **Optional KMS encryption**: `kms_key_id` lets a secret use a customer-managed KMS key instead of the AWS-managed default (`aws/secretsmanager`).
- **Deliberate recovery window**: `recovery_window_in_days` (default `30`) controls how long AWS Secrets Manager waits before permanently deleting a secret after `terraform destroy`; `0` means immediate, non-recoverable deletion (see [Security Features](#security-features)).
- **Optional resource policy**: `resource_policy_json` attaches a caller-supplied IAM resource policy via `aws_secretsmanager_secret_policy`. The module does not template or generate this document.
- **Rotation wiring, not rotation logic**: `rotation_lambda_arn` wires `aws_secretsmanager_secret_rotation` to an existing Lambda function. This module does **not** create the rotation Lambda — the caller owns its code and permissions.

## Usage

Pin the module to a release tag:

```hcl
module "secrets" {
  source = "git::https://github.com/AIRCLOUD-PL/aws-secrets-manager-module.git?ref=v1.0.0"

  secrets = {
    app-api-key = {
      name = "app/api-key"

      # In practice this comes from a variable, a secrets pipeline, or is
      # left null for a container-only secret (see examples/).
      secret_value = var.app_api_key_value
    }
  }

  tags = {
    ManagedBy = "terraform"
  }
}
```

All inputs and outputs are listed in the generated reference below ([Inputs](#inputs), [Outputs](#outputs)). Worked examples live in [`examples/`](examples/).

## Security Features

- **Sensitive by design**: `secret_value` is wrapped in `sensitive()` at the one place it reaches a resource argument (`aws_secretsmanager_secret_version.secret_string` in `main.tf`), and the AWS provider's own resource schema already marks `secret_string` as sensitive — Terraform never prints the value in plan/apply output, on top of either protection alone.
- **`var.secrets` is deliberately not variable-level `sensitive`**: Terraform forbids sensitive values in a `for_each` argument, and this module's resources are `for_each` over `var.secrets`. Marking the whole variable sensitive would break the module outright, so sensitivity is applied narrowly, at the point `secret_value` is actually used, instead of at the top of the variable.
- **No value outputs, ever**: `secret_arns` and `secret_names` are the only outputs. Both are identifiers (ARN, name), never secret material, so neither is marked sensitive. No output returns a secret value, a version payload, or anything derived from one.
- **Recovery window tradeoff**: the default `recovery_window_in_days = 30` gives a 30-day grace period during which a deleted secret can still be recovered. Setting it to `0` deletes the secret immediately and permanently on destroy, with no recovery window at all — useful for disposable dev/test secrets, dangerous for anything you might need to recover. The module validates the value to `0` or `7`-`30` (AWS Secrets Manager's own limits) but never defaults to `0`.
- **Optional KMS, never implicit**: when `kms_key_id` is left `null`, AWS Secrets Manager encrypts the secret with its own AWS-managed key (`aws/secretsmanager`) — a safe default, but with less control over the key policy and audit trail than a customer-managed key. Setting `kms_key_id` is always an explicit, visible choice.
- **Rotation logic stays out of this module**: `aws_secretsmanager_secret_rotation` is only wired up when the caller supplies an existing `rotation_lambda_arn`. The Lambda's code, IAM role and resource-based policy (allowing Secrets Manager to invoke it) are the caller's responsibility, kept separate from — and reviewable independently of — this module.

## Examples

See the [examples](./examples/) directory for complete usage examples:

- [Basic Secret](./examples/basic-secret/) — a single secret with an initial placeholder value, default recovery window, no KMS key, no rotation.
- [Complete Secrets](./examples/complete-secrets/) — a customer-managed KMS key and resource policy, an immediate-deletion (`recovery_window_in_days = 0`) dev/test secret, a container-only secret with no initial value, and rotation wired to a placeholder Lambda ARN.

## Contributing

Please read our [contributing guidelines](CONTRIBUTING.md) before submitting pull requests.

## License

This module is licensed under the MIT License. See [LICENSE](LICENSE) for details.

## Reference

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.5.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | ~> 6.0 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_aws"></a> [aws](#provider\_aws) | 6.75.0 |

## Modules

No modules.

## Resources

| Name | Type |
| ---- | ---- |
| [aws_secretsmanager_secret.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret) | resource |
| [aws_secretsmanager_secret_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_policy) | resource |
| [aws_secretsmanager_secret_rotation.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_rotation) | resource |
| [aws_secretsmanager_secret_version.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/secretsmanager_secret_version) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_secrets"></a> [secrets](#input\_secrets) | Map of secrets to create, keyed by a logical secret name (used only inside this<br/>module, not as the AWS secret name itself).<br/><br/>Each entry supports:<br/>  - name: the actual AWS Secrets Manager secret name (required).<br/>  - description: human-readable description shown in the AWS console.<br/>    Optional, defaults to "".<br/>  - kms\_key\_id: KMS key ID or ARN used to encrypt the secret. Optional,<br/>    defaults to null, in which case AWS Secrets Manager uses its own<br/>    AWS-managed key (aws/secretsmanager) at no extra cost but with less<br/>    control over the key policy and audit trail.<br/>  - recovery\_window\_in\_days: number of days AWS Secrets Manager waits<br/>    before permanently deleting the secret after a destroy. Optional,<br/>    defaults to 30. Must be 0 or between 7 and 30. 0 means immediate,<br/>    non-recoverable deletion - useful for disposable dev/test secrets,<br/>    dangerous for anything else, since there is no undo once applied.<br/>  - secret\_value: the initial secret value (a string), passed to<br/>    aws\_secretsmanager\_secret\_version.secret\_string. Optional, defaults<br/>    to null. This value is wrapped in sensitive() before it reaches the<br/>    resource argument (main.tf), and the aws\_secretsmanager\_secret\_version<br/>    resource schema itself also marks secret\_string as sensitive, so<br/>    Terraform never prints it in plan/apply output. NOTE: var.secrets as<br/>    a whole is intentionally NOT declared `sensitive = true` at the<br/>    variable block level - Terraform forbids sensitive values in a<br/>    for\_each argument, and this module's core design is a single<br/>    for\_each over var.secrets. Marking the whole variable sensitive<br/>    would break that. Sensitivity is applied narrowly, at the one place<br/>    secret\_value is actually used, instead. When secret\_value is null,<br/>    this module only creates the secret container (no version), for<br/>    callers who populate the value out-of-band after creation and never<br/>    want it to pass through Terraform state or configuration at all.<br/>  - rotation\_lambda\_arn: ARN of an existing Lambda function that<br/>    implements the rotation logic for this secret. Optional, defaults to<br/>    null. When set, this module wires up aws\_secretsmanager\_secret\_rotation<br/>    to that Lambda. This module does NOT create the rotation Lambda<br/>    itself - the caller is responsible for its code, permissions and<br/>    resource-based policy allowing Secrets Manager to invoke it.<br/>  - rotation\_days: how often (in days) to rotate, via rotation\_rules.<br/>    Optional, defaults to 30. Only meaningful when rotation\_lambda\_arn<br/>    is set.<br/>  - resource\_policy\_json: a raw IAM resource-policy JSON document (as a<br/>    string) to attach to the secret via aws\_secretsmanager\_secret\_policy.<br/>    Optional, defaults to null. This module does not template or<br/>    generate this document - the caller supplies the complete JSON.<br/>  - tags: additional tags merged with var.tags for this secret. Optional,<br/>    defaults to {}. | <pre>map(object({<br/>    name                    = string<br/>    description             = optional(string, "")<br/>    kms_key_id              = optional(string, null)<br/>    recovery_window_in_days = optional(number, 30)<br/>    secret_value            = optional(string, null)<br/>    rotation_lambda_arn     = optional(string, null)<br/>    rotation_days           = optional(number, 30)<br/>    resource_policy_json    = optional(string, null)<br/>    tags                    = optional(map(string), {})<br/>  }))</pre> | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags applied to every resource created by this module, merged with each secret's own tags. | `map(string)` | `{}` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_secret_arns"></a> [secret\_arns](#output\_secret\_arns) | Map of logical secret name to the created secret's ARN. ARNs are identifiers, not secret material, so this output is not sensitive. |
| <a name="output_secret_names"></a> [secret\_names](#output\_secret\_names) | Map of logical secret name to the created secret's actual AWS Secrets Manager name. |
<!-- END_TF_DOCS -->

---

## Part of the AIRCLOUD Terraform module catalog

Browse all modules with usage snippets in the [module catalog](https://aircloud-pl.github.io/) or on [github.com/AIRCLOUD-PL](https://github.com/AIRCLOUD-PL). Built and maintained by [AIRCLOUD](https://aircloud.com.pl): DevOps, cloud and AI engineering. Need a hand with AWS landing zones or platform engineering? See [aircloud.com.pl/consulting](https://aircloud.com.pl/consulting).
