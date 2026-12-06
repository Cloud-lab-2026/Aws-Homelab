# Validation record

[Documentation index](README.md)

Checked December 5, 2026 on a Linux x86-64 authoring workstation with Terraform **1.15.9**, using **hashicorp/aws 6.75.0**. Provider versions and signed checksums are recorded in `networking/.terraform.lock.hcl`.

## Cost-minimal revision — December 6, 2026

Formatting, provider-schema validation and all three mocked tests passed after removing NAT/public IP provisioning. A resource-type inventory confirmed only baseline network/security resources remain, and AWS has no internal internet default route. Local Markdown targets and Bash syntax were checked. No real cloud plan, apply or deletion was performed. The December 5 installation and external-link checks below remain historical; workstation installers were not rerun for this revision.

## Completed original local checks

- Terraform formatting, including test files.
- Provider initialization without a cloud backend.
- Terraform provider-schema validation.
- Three mocked Terraform tests: network/security defaults, trusted administrator input, and rejection of world-open administrator CIDRs.
- Local Markdown link targets (130 links across both repositories), required documentation, Bash code-block syntax, and sensitive-file Git exclusions.
- Official web/download references checked with HTTP HEAD: 21 returned 200; Azure Portal rejects automated access (403), and the Azure pricing API rejects HEAD (405). Its GET endpoint was used successfully for the pricing research. These two responses are not treated as broken links.

The mock provider replaces cloud operations, including the AWS test's simulated apply. Tests create no real cloud resources and require no cloud credentials. They check configuration relationships, not real provider behavior or network reachability.

## Reproduce the Terraform checks

From the repository root:

```text
terraform -chdir=networking init -backend=false
terraform -chdir=networking fmt -check -recursive
terraform -chdir=networking validate
terraform -chdir=networking test
```

`init` needs internet access to obtain providers unless already cached. Provider processes require permission to open their local communication sockets; a restricted sandbox can prevent schema loading even with a valid binary. On the authoring workstation, validation and tests were run with that local restriction lifted.

## Not yet verified

- Clean Windows or Ubuntu installation in a disposable machine; setup steps were reviewed against vendor documentation, not executed on the user's workstation.
- Actual cloud authentication, account permissions, quotas, regional capacity or subscription policies.
- A real cloud plan/apply/destroy or host connectivity test.
- Fresh student-machine clone and authentication remain untested. GitHub URLs were configured on December 6, 2026; this does not change the cloud-validation limitations above.

No existing cloud infrastructure was inspected or modified. Follow the deployment and acceptance checks in [operations](operations.md) once a sandbox account is selected.
