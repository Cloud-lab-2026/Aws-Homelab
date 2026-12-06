# Estimated pricing and sizing recommendations

[Documentation index](README.md) · [README sizing table](../README.md)

## Estimate basis

Rates checked **December 5, 2026**, **USD**, AWS US East (Ohio). These are public retail On-Demand, shared-tenancy estimates, not a quote. No reservation, savings plan, Spot pricing, student credit, promotional allowance, negotiated discount or tax is included. Windows rates include Windows Server licensing, not SQL Server or other paid software. Linux assumes an image with no OS subscription surcharge.

Compute month = hourly rate × **730 running hours**. The classroom example uses **100 running hours per VM**. Round only after calculating totals. Storage remains provisioned for the full month in both examples. Prices, quotas and availability can change; check again before deployment.

## Recommended three-host lab

| Role | AMD size | RAM | OS disk | Compute/hour | 730 hours |
|---|---|---|---|---:|---:|
| Linux bastion | t3a.medium | 4 GiB | 32 GiB gp3 | $0.0376 | $27.45 |
| Internal Linux | t3a.medium | 4 GiB | 32 GiB gp3 | $0.0376 | $27.45 |
| Windows Server | t3a.large | 8 GiB | 128 GiB gp3 | $0.1028 | $75.04 |

All sizes have 2 vCPUs. Compute total: **$129.94** continuously, or **$17.80** at 100 hours each.

For comparison, t3a.large Linux is $0.0752/hour ($54.90 at 730 hours). t3a.medium Windows is $0.0560/hour ($40.88); 8 GiB remains the Windows recommendation.

### EBS storage

Use encrypted, single-AZ `gp3` at the included 3,000 IOPS and 125 MiB/s. Ohio storage is estimated at **$0.08/GiB-month**:

| Size | Estimated monthly capacity charge |
|---|---:|
| 32 GiB | $2.56 |
| 64 GiB | $5.12 |
| 128 GiB | $10.24 |
| Two 32 GiB + one 128 GiB disks | $15.36 |

Compute plus these full-month disks: **$145.30** at 730 compute hours, or **$33.16** at 100 hours each. No additional IOPS/throughput is provisioned. AMI root disk defaults vary; Terraform should request the recommended capacity explicitly and cannot shrink below the image snapshot size.

### Source and refresh method

- [Official EC2 Ohio regional JSON price catalog](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-2/index.json)
- [AWS T3/T3a specifications](https://aws.amazon.com/ec2/instance-types/t3/)
- [EBS pricing](https://aws.amazon.com/ebs/pricing/)
- [AWS pricing calculator](https://calculator.aws/)

In the catalog select the exact instance type, Linux/Windows, shared tenancy, no preinstalled software, used capacity and OnDemand terms. For Windows choose the license-included meter, not BYOL or “without licenses.” For EBS choose ordinary single-AZ gp3 capacity, not multi-AZ or extra performance meters.

## Costs not included

The default empty-network build has an estimated **$0/month baseline resource charge**, excluding usage and account-specific policies. It creates no NAT Gateway, public IP, VM, disk, VPN, paid endpoint, or managed bastion. The earlier VM/storage estimates are optional future compute recommendations, not resources deployed now. Internet access and remote entry are not included. Additional traffic, snapshots, backups, paid OS images, logging/security services and taxes can add costs when workloads are introduced.

T3a defaults to Unlimited. Future compute must explicitly choose Standard credit mode to avoid surplus-credit charges; performance then drops when credits are exhausted. These sizes suit intermittent teaching exercises, not sustained heavy analysis or a large SIEM.

## Control spending

Set budget alerts before applying. For later compute, stop EBS-backed EC2 instances between sessions; merely closing SSH/RDP does not stop compute billing. Retained disks and any optional paid networking still cost money. Deploy only the hosts needed for each exercise. When upgrading an older deployment, verify that its NAT and public IP resources were actually deleted. Destroy future compute first because its NICs depend on the subnets.

Local LLMs must preserve the AMD size and storage recommendations in [AGENTS.md](../AGENTS.md), and refresh this table when intentionally changing defaults or pricing assumptions.

## Cost-minimal network revision — December 6, 2026

The no-NAT/no-public-IP baseline supersedes the earlier all-subnet internet-access design. Outbound security rules are permissions, not an internet service. Keep the agreed AMD sizes and standard SSD recommendations when compute is requested; do not launch all recommended hosts automatically.

[AWS internet gateway cost and connectivity requirements](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html) and [VPC pricing](https://aws.amazon.com/vpc/pricing/).

## Seven-host build (December 6, 2026)

The earlier three-host comparison is historical. The implemented default inventory is **three Windows Servers, three Rocky Linux VMs and one Windows Server 2022 Desktop Experience jump host**. Multiply the unit prices by actual VM counts and running hours. The network stack still has no NAT; compute now explicitly adds jump-host public addressing. Four t3a.large Windows VMs plus three t3a.medium Linux VMs total an estimated $382.52/month compute at 730 hours, using the December 5 unit rates. 608 GiB gp3 retained for the full month adds $48.64, for $431.16 before public IPv4, traffic, snapshots, taxes and other services. Auto-assigned public IPv4 is released on stop; there is no Elastic IP. Public IPv4 usage and any applicable IPv6 resource pricing must be checked in the regional calculator. A shutdown does not remove OS disks; retained disks remain billable.

Use [compute lifecycle](compute.md) to build only the needed groups, stop/deallocate between sessions, and destroy disposable systems. No new cloud prices were fetched for this inventory update; the earlier unit-price date still applies.
