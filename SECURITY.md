# Security Policy

## Supported Versions

We actively support the following versions with security updates:

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | :white_check_mark: |
| < 1.0   | :x:                |

## Reporting a Vulnerability

If you discover a security vulnerability in this Terraform module, please report it to our security team.

### How to Report

1. **Do not create a public GitHub issue** for security vulnerabilities
2. Email security@aircloud.pl with details
3. Include:
   - Description of the vulnerability
   - Steps to reproduce
   - Potential impact
   - Suggested fix (if any)

### Response Timeline

- **Initial Response**: Within 24 hours
- **Vulnerability Assessment**: Within 72 hours
- **Fix Development**: Within 1-2 weeks for critical issues
- **Public Disclosure**: After fix is deployed

## Security Best Practices

This module implements several security best practices:

- **Sensitive by default**: every variable that can carry a secret value (`secrets[*].secret_value`) is declared `sensitive = true`, so Terraform redacts it from plan/apply output and `terraform show`. No module output ever returns a secret value or version payload — only ARNs and names, which are identifiers, not material to protect.
- **No values baked into the module**: this module never generates or stores a secret value itself. The caller decides how the value reaches Terraform (environment variable, secrets pipeline, `TF_VAR_*`, etc.); the module only creates the container and, optionally, wires one initial version.
- **Optional KMS encryption**: `kms_key_id` lets every secret use a customer-managed KMS key instead of the AWS-managed default (`aws/secretsmanager`), for callers who need their own key policy, rotation and audit trail.
- **Deliberate recovery window**: `recovery_window_in_days` defaults to 30 (AWS Secrets Manager's safe default) and is validated to `0` or `7`-`30`. `0` means immediate, non-recoverable deletion — the module allows it but does not default to it, so an accidental `terraform destroy` doesn't silently destroy an unrecoverable secret.
- **Rotation wiring, not rotation logic**: `aws_secretsmanager_secret_rotation` is wired up only when the caller supplies an existing `rotation_lambda_arn`. This module does not create or manage the rotation Lambda itself, so rotation logic (and its own IAM permissions) stays under the caller's control and review.
- **Compliance**: supports common CIS AWS Foundations Benchmark patterns for secrets management (no plaintext outputs, encryption at rest via KMS, access control via `resource_policy_json`/`aws_secretsmanager_secret_policy`).

## Security Scanning

We use automated tools to scan for vulnerabilities:

- **Checkov**: Infrastructure as Code security scanning
- **TFLint**: Terraform linting and best practices
- **Trivy**: Container and IaC vulnerability scanning
- **gitleaks**: secret-shaped string detection, run before every commit

## Contact

For security-related questions: security@aircloud.pl
