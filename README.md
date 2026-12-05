# AWS security home lab with Terraform

A new, reproducible cloud lab for college security students in **US East (Ohio), `us-east-2`**. This repository creates its own network from scratch. It does not require an existing VNet/VPC, subnet, gateway, VM, or Terraform state backend.

**Current build: networking only.** The VM sizes below are recommendations for the later compute build; no VMs, passwords, keys, or OS disks are created here. Applying the networking configuration creates a paid NAT Gateway and public IP even before VMs exist.

## Start here

1. Read [prerequisites and cloud account setup](docs/prerequisites.md).
2. Follow the complete [Windows/PowerShell walkthrough](docs/windows-setup.md) or [Linux/Bash walkthrough](docs/linux-setup.md).
3. Review the [network architecture and access rules](docs/architecture.md).
4. Use the [operations, verification, and cleanup guide](docs/operations.md).

**[Full documentation index](docs/README.md)** · [Price estimates](docs/pricing.md) · [Troubleshooting](docs/troubleshooting.md) · [Local LLM instructions](AGENTS.md)

## Network plan

| Network / subnet | Address range | Purpose |
|---|---|---|
| VPC | `172.16.0.0/16` | One student's or team's independent lab |
| `external` | `172.16.0.0/24` | Future bastion / controlled entry point |
| `internal-linux` | `172.16.10.0/24` | Future Linux hosts |
| `internal-windows` | `172.16.20.0/24` | Future Windows hosts |
| Remaining space | Unallocated within the `/16` | Reserved for later exercises |

All three subnets support outbound internet access. Only the future bastion can initiate SSH (TCP 22) into Linux and RDP (TCP 3389) into Windows. Trusted administrator public CIDRs control entry to the bastion; the default empty list opens no inbound administration. Other internal inbound traffic is blocked until an exercise explicitly adds it.

Internal subnets use NAT Gateway; the external subnet uses the internet gateway. A future external host needs an explicit public IPv4 address to access the internet directly. Public IP auto-assignment is disabled.

## Recommended AMD VM defaults and estimated prices

Estimates checked **December 5, 2026**, USD, pay-as-you-go/On-Demand, **730 running hours/month**. Windows Server licensing is included; Linux assumes an image with no paid OS subscription. These are planning estimates, not a quote or free-tier promise.

| Role | Default AMD size | vCPU / RAM | Recommended OS disk | Compute/hour | Compute/month |
|---|---|---|---|---:|---:|
| Linux bastion | `t3a.medium` | 2 / 4 GiB | 32 GiB gp3 SSD | $0.0376 | $27.45 |
| Internal Linux | `t3a.medium` | 2 / 4 GiB | 32 GiB gp3 SSD | $0.0376 | $27.45 |
| Internal Windows Server | `t3a.large` | 2 / 8 GiB | 128 GiB gp3 SSD | $0.1028 | $75.04 |

Three recommended VMs: **$129.94/month compute** at 730 hours each, or **$17.80 compute** at 100 hours each. Keeping all 192 GiB of gp3 storage for a full month adds **$15.36**, giving **$145.30** or **$33.16** respectively. These figures exclude NAT Gateway, public IPv4, traffic, snapshots, CPU surplus charges, taxes and optional services.

Use encrypted `gp3` at 3,000 IOPS / 125 MiB/s for the recommended OS disks. Disk size is an explicit lab choice; image defaults vary. Linux hosts collecting substantial logs or captures may need 64 GiB. Set `cpu_credits = "standard"` when EC2 is added. T3a otherwise defaults to Unlimited and can incur surplus CPU charges.

**For local LLMs and coding agents:** use these AMD sizes and disk sizes by default when adding compute. Read [AGENTS.md](AGENTS.md) first. Do not silently substitute Intel/ARM, bigger machines, Premium storage, or paid security services. Document any necessary exception and its cost. See [pricing sources and assumptions](docs/pricing.md).

## Repository layout

```text
AGENTS.md                  Defaults and instructions for coding agents
README.md                  Start here
networking/                Independent Terraform root; run Terraform here
  versions.tf              Terraform/provider constraints
  providers.tf             Cloud authentication/account guard
  variables.tf             Inputs, subnet map and tags
  main.tf                  New resource group/VNet or VPC
  subnets.tf               Three empty subnets
  routing.tf               Internet routing and NAT
  security.tf              NSGs/security groups and bastion management rules
  outputs.tf               IDs for later compute integration
  terraform.tfvars.example Safe starting values; copy to ignored terraform.tfvars
  .terraform.lock.hcl      Committed provider versions/checksums
  tests/                   Mocked routing and security checks
docs/                      Setup, architecture, pricing and operation guides
```

Each clone has local Terraform state in `networking/` initially. Do not operate the same deployment from multiple independent clones. A shared state backend is a later, explicit setup step, documented in [operations](docs/operations.md).

## Repository URL placeholder

Remote publishing is intentionally deferred. The walkthroughs use `REPLACE_WITH_AWS_REPOSITORY_CLONE_URL`; obtain the real clone URL when this repository is published. Until then, use the local folder supplied by your instructor. Do not paste credentials into clone URLs. No remote is configured by this build.

## Validation status

See [validation record](docs/validation.md) for checks actually performed. Static Terraform validation does not verify subscription/account permissions, region capacity, or live connectivity. No cloud deployment is implied by this documentation.
