# Troubleshooting

[Documentation index](README.md) · [Operations](operations.md)

Stop at the first failed step. Capture the exact error with account IDs or sensitive values redacted before asking for help. Never post tokens, private keys, passwords, state or full binary plans.

| Symptom | Check and resolution |
|---|---|
| `git`, `terraform`, or cloud CLI not found | Reopen the terminal after installation. Windows: `Get-Command terraform`; Linux: `command -v terraform`. Verify the installation directory is in PATH. |
| Download or provider installation fails | Check DNS, proxy and HTTPS access to the official vendor and Terraform Registry. Do not disable TLS verification. Retry `terraform init` after resolving access. |
| Clone URL does not resolve | `REPLACE_WITH_...` is a placeholder. Obtain the real URL; there is no published remote yet. |
| Private Git clone denied | Authenticate to the Git host separately from the cloud. Check repository access and supported credential-helper/SSH setup. |
| `terraform.tfvars` not read on Windows | Ensure Notepad did not save `terraform.tfvars.txt`; enable file-extension display. |
| “No configuration files” | Change into the repository's `networking/` directory. |
| Input validation fails | Replace the subscription/account placeholder, use a valid owner and lab name, and supply valid IPv4 `/24`–`/32` admin CIDRs or leave the list empty. |
| Authentication expired | Run `aws sso login --profile security-lab`, restore AWS_PROFILE in this shell, then inspect `aws sts get-caller-identity`. |
| Wrong cloud account | The provider account allow-list intentionally blocks another account. Select the correct role/profile; do not change account_id to bypass the guard. |
| Permission denied creating resources | Ask the instructor to check sandbox role scope and policies against [prerequisites](prerequisites.md). Do not switch to production/root credentials. |
| Quota or region restriction | Check public-IP/NAT quotas and subscription policy. For future compute, check exact AMD size availability; price listings are not capacity guarantees. |
| Apply failed midway | Preserve state, inspect the exact error and cloud resources, fix the cause, and plan again. Do not delete state or start from a new clone. |
| State lock conflict | Confirm whether another Terraform process/operator is active. Do not force-unlock an active operation. |
| NAT exists but host cannot browse | Verify route-table associations, NAT Available status, NAT EIP/IGW path, SG egress and host DNS. An external host needs its own explicit public IPv4. |
| Bastion login fails | No bastion exists in the current build. Later check trusted public CIDR, bastion public IP, management service, key/password and OS firewall. |
| Bastion cannot reach an internal host | Attach the output bastion SG only to the bastion and the matching internal SG to the target. Use the target private IP. |
| Ping fails but SSH works | ICMP is not allowed by the baseline; test the intended TCP port. |
| AD domain join fails | Only SSH/RDP management is configured. Domain services require a separate explicit DNS/domain-port design. |
| Destroy reports dependencies | Inspect later compute, NICs and manually added dependencies. Destroy dependent lab resources first, without removing unrelated infrastructure. |
| Charges after closing the terminal | NAT and public IPs remain provisioned until destroyed. Later VMs must be stopped to stop compute charges; retained disks still cost money. |

## Useful read-only checks

```text
git status
terraform version
terraform providers
terraform validate
terraform state list
```

Also inspect `aws --version`, `aws configure list`, and `aws sts get-caller-identity`. Environment credentials can take precedence over a profile; inspect your configured credential source without printing secrets.

## If a check is still unresolved

Provide your workstation OS/architecture, tool versions, command, redacted error, lab region, and whether failure happened during init, plan, apply or destroy. Include what resources already exist after a partial apply. Never claim a deployment succeeded just because static validation passed.
