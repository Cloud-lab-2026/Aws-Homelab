# AWS security home lab with Terraform

A new, reproducible cloud lab for college security students in **US East (Ohio), `us-east-2`**. This repository creates its own network from scratch. It does not require an existing VNet/VPC, subnet, gateway, VM, or Terraform state backend.

**Current build: network plus three independent compute stacks.** Optional compute creates three Windows Servers (2019/2022/2025), three Rocky Linux 9 servers, and one external Windows Server 2022 Desktop Experience jump host. Internal hosts have private IPv4 only; the jump has public IPv4 and IPv6. No NAT Gateway is provisioned. Public addresses belong to the jump-host compute stack.

**[Build / destroy / stop / start instructions](docs/compute.md)** include separate commands for each group and public-IP release behavior.

## Start here

**New student? Follow the [first complete build checklist](docs/first-build.md).** It ties account setup, tools, quota, networking, keys, all seven VMs and cleanup into one ordered path.

1. Read [prerequisites and cloud account setup](docs/prerequisites.md).
2. Follow the complete [Windows/PowerShell walkthrough](docs/windows-setup.md) or [Linux/Bash walkthrough](docs/linux-setup.md).
3. Review the [network architecture and access rules](docs/architecture.md).
4. Follow [independent compute deployment and lifecycle](docs/compute.md).
5. Use the [operations, verification, and cleanup guide](docs/operations.md).

**[Full documentation index](docs/README.md)** · [Price estimates](docs/pricing.md) · [Troubleshooting](docs/troubleshooting.md) · [Local LLM instructions](AGENTS.md)

## Network plan

| Network / subnet | Address range | Purpose |
|---|---|---|
| VPC | `172.17.0.0/16` | One student's or team's independent lab |
| `external` | `172.17.0.0/24` | Windows jump host |
| `internal-linux` | `172.17.10.0/24` | Three Rocky Linux hosts |
| `internal-windows` | `172.17.20.0/24` | Server 2019 / 2022 / 2025 |
| Remaining space | Unallocated within the `/16` | Reserved for later exercises |

Outbound traffic is permitted by security rules, but no internet egress service is provisioned for private hosts. Only the jump host can initiate SSH (TCP 22) into Linux and RDP (TCP 3389) into Windows. Trusted administrator public CIDRs control entry to the bastion; the default empty list opens no inbound administration. Other internal inbound traffic is blocked until an exercise explicitly adds it.

Internal subnets have local routing only. External retains a route to the no-hourly-charge internet gateway, but networking itself allocates no public IPv4 and subnet-wide auto-assignment remains disabled. The jump-host compute stack explicitly requests public IPv4/IPv6; internal routes remain local-only.

**Cost priority:** no managed NAT or managed bastion. Public addresses are allocated only by the requested jump-host stack. The empty-network baseline is estimated at **$0/month** for the resources it provisions, before usage or account-specific services. Use only the VMs needed for an exercise and stop/deallocate them afterward. Jump-host public IPv4 and internet transfer can be billable; public IPv6 addresses are free. See the [network cost verification](docs/pricing.md#network-cost-verification--december-6-2026).

## AMD VM defaults and estimated unit prices

Estimates checked **December 5, 2026**, USD, pay-as-you-go/On-Demand, **730 running hours/month**. Windows Server licensing is included; Linux assumes an image with no paid OS subscription. These are planning estimates, not a quote or free-tier promise.

| Role | Count | AMD size | OS disk each | Compute/hour each | Compute/month each |
|---|---:|---|---|---:|---:|
| Rocky Linux 9 | 3 | `t3a.medium` | 32 GiB gp3 | $0.0376 | $27.45 |
| Windows Server 2019/2022/2025 | 3 | `t3a.large` | 128 GiB gp3 | $0.1028 | $75.04 |
| Windows Server 2022 jump host | 1 | `t3a.large` | 128 GiB gp3 | $0.1028 | $75.04 |

Seven-host compute estimate: **$382.52/month** at 730 hours each or **$52.40** at 100 hours each. Retaining 608 GiB of gp3 disks for a full month adds **$48.64**, giving **$431.16** or **$101.04**, respectively, before jump public IPv4, traffic, snapshots and taxes.

Use encrypted `gp3` at 3,000 IOPS / 125 MiB/s for the recommended OS disks. Disk size is an explicit lab choice; image defaults vary. Linux hosts collecting substantial logs or captures may need 64 GiB. Set `cpu_credits = "standard"` when EC2 is added. T3a otherwise defaults to Unlimited and can incur surplus CPU charges.

**For local LLMs and coding agents:** keep these AMD sizes and disk sizes as the compute defaults. Read [AGENTS.md](AGENTS.md) first. Do not silently substitute Intel/ARM, bigger machines, Premium storage, or paid security services. Document any necessary exception and its cost. See [pricing sources and assumptions](docs/pricing.md).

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
  routing.tf               Minimal routing; no NAT or allocated public IP
  security.tf              NSGs/security groups and bastion management rules
  outputs.tf               IDs and context for compute stacks
  terraform.tfvars.example Safe starting values; copy to ignored terraform.tfvars
  .terraform.lock.hcl      Committed provider versions/checksums
  tests/                   Mocked routing and security checks
compute/windows-servers/   Three Windows Server VMs; independent state
compute/rocky-linux/       Three Rocky Linux 9 VMs; independent state
compute/jump-host/         Dual-stack public jump host; independent state
scripts/lab.py             Stop/start/status and Azure IP-release helper
docs/                      Setup, architecture, pricing and operation guides
```

Each clone has local Terraform state in `networking/` initially. Do not operate the same deployment from multiple independent clones. A shared state backend is a later, explicit setup step, documented in [operations](docs/operations.md).

## GitHub repository

[Cloud-lab-2026/Aws-Homelab](https://github.com/Cloud-lab-2026/Aws-Homelab)

The student walkthroughs use HTTPS: `https://github.com/Cloud-lab-2026/Aws-Homelab.git`. The maintainer SSH remote is `git@github.com:Cloud-lab-2026/Aws-Homelab.git`. Never include credentials in a clone URL.

## Validation status

See [validation record](docs/validation.md) for checks actually performed. Static Terraform validation does not verify subscription/account permissions, region capacity, or live connectivity. No cloud deployment is implied by this documentation.

[Remote access guide](docs/remote-access.md): Windows jump host, optional Linux WireGuard/Tailscale access, and optional Azure–AWS WireGuard routing.

**Existing deployments:** changing the primary VPC CIDR from `172.16.0.0/16` to `172.17.0.0/16` requires replacement. Back up lab data, destroy dependent compute with reviewed plans, then rebuild networking and compute. Do not delete state or apply this network replacement under running workloads. New deployments use 172.17 directly.

New to AI-assisted coding? Follow the [student guide to local LLM code changes](docs/local-llm.md) for a small first exercise and a reviewed Terraform workflow.
