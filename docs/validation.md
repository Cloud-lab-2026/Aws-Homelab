# Validation record

[Documentation index](README.md)

## Student first-build review — December 6, 2026

Reviewed the account-to-cleanup path and added an ordered first-build checklist, required remote clients, quota guidance, stack-scoped keys, explicit jump-first ordering and first-login instructions. RSA examples use 4096 bits; AWS password recovery uses a protected local PEM key. Optional VPN hosts remain documentation-only and outside the default build.

All four Terraform roots initialized using their locked cached providers, passed schema validation and formatting checks; **14 mocked Terraform tests and five Python lifecycle tests passed** in this repository. Across both repositories, 260 local Markdown links/anchors and Bash code blocks passed checks. Of 65 unique external URLs checked with HEAD, 62 returned success; the Identity Center console and Azure Retail Prices API reject HEAD (405), and the AWS repository hides its unauthenticated page (404). Authenticated Git fetch from both configured origins succeeded without remote-only commits.

This is a documentation, source and mocked-test review. A clean Windows/Ubuntu installation, actual subscription/account quota, current image access, real cloud apply, guest boot/activation, SSH/RDP and VPN connectivity remain untested. Follow the first-build acceptance checks in the student's sandbox; do not interpret mock tests as deployment evidence. The maintainer authorized publication of the reviewed repositories; no cloud deployment was requested or performed.


## Independent compute checks — December 6, 2026

All four roots in this repository (networking, windows-servers, rocky-linux, jump-host) initialized and passed provider-schema validation. Nine mocked Terraform test runs passed; five Python lifecycle tests passed. Tests cover default machine counts, independent host selection, internal address isolation, trusted admin CIDRs, and the jump host’s dual-stack addressing and stop behavior. Python tests reject unrelated changes during an Azure IP release, require explicit apply confirmation, reject an AWS account mismatch and scope per-host operations.

Documentation links and Bash/Python syntax passed local checks; state, variable files, plans and provider caches remain ignored. No cloud credentials, AMI/SKU capacity check, live plan/apply, OS boot, RDP/SSH session, public-IP release or Windows/Ubuntu clean-machine install was exercised. Mock tests cannot prove image availability, licensing eligibility or end-to-end connectivity. These checks were recorded before publication; they do not demonstrate live deployment.

Reproduce compute checks for each root with `terraform -chdir=compute/STACK init -backend=false`, `validate`, and `test` (repeat the `-chdir` flag for each command). Run helper checks from the repo root with `python -m unittest discover -s tests -v`. No real cloud operations run in these tests.

Checked December 5, 2026 on a Linux x86-64 authoring workstation with Terraform **1.15.9**, using **hashicorp/aws 6.75.0**. Provider versions and signed checksums are recorded in `networking/.terraform.lock.hcl`.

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

## Network pricing and documentation check — December 6, 2026

Inventoried Terraform network resources across all four roots and checked official provider pricing. Standalone networking resources have no standing charge; compute-associated public IPv4 and applicable transfer charges prevent a zero-cost claim for the full lab. See [network cost verification](pricing.md#network-cost-verification--december-6-2026). No Terraform configuration or cloud resources were changed.

## Remote access and cross-cloud routing — December 6, 2026

Provider-schema validation passed for the changed networking configuration. 14 mocked Terraform runs passed across the changed roots (9 networking and 5 compute runs). Coverage includes disabled-by-default VPN rules, WireGuard UDP 51820 restrictions, rejection of world-open inputs, cross-cloud route targets and remote management boundaries plus exact AWS VM addresses in 172.17.0.0/16. Formatting, local documentation links and Bash code-block syntax were checked. The optional Linux bastions remain documentation-only; no WireGuard/Tailscale install, cloud apply or live tunnel verification was performed. These checks did not perform cloud deployment.
