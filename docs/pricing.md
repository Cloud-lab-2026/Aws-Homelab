# Estimated pricing and sizing recommendations

[Documentation index](README.md) · [README sizing table](../README.md)

## Estimate basis

Rates checked **December 5, 2026**, **USD**, AWS US East (Ohio). These are public retail On-Demand, shared-tenancy estimates, not a quote. No reservation, savings plan, Spot pricing, student credit, promotional allowance, negotiated discount or tax is included. Windows rates include Windows Server licensing, not SQL Server or other paid software. Linux assumes an image with no OS subscription surcharge.

Compute month = hourly rate × **730 running hours**. The classroom example uses **100 running hours per VM**. Round only after calculating totals. Storage remains provisioned for the full month in both examples. Prices, quotas and availability can change; check again before deployment.

## Recommended seven-host lab

| Role | Count | AMD size | OS disk each | Compute/hour each |
|---|---:|---|---|---:|
| Rocky Linux 9 | 3 | t3a.medium | 32 GiB gp3 | $0.0376 |
| Windows Server 2019/2022/2025 | 3 | t3a.large | 128 GiB gp3 | $0.1028 |
| Windows Server 2022 jump host | 1 | t3a.large | 128 GiB gp3 | $0.1028 |

All sizes have 2 vCPUs; Linux has 4 GiB RAM and Windows has 8 GiB. Compute totals are **$382.52** at 730 hours each or **$52.40** at 100 hours each.

For comparison, t3a.large Linux is $0.0752/hour ($54.90 at 730 hours). t3a.medium Windows is $0.0560/hour ($40.88); 8 GiB remains the Windows recommendation.

### EBS storage

Use encrypted, single-AZ `gp3` at the included 3,000 IOPS and 125 MiB/s. Ohio storage is estimated at **$0.08/GiB-month**:

| Size | Estimated monthly capacity charge |
|---|---:|
| 32 GiB | $2.56 |
| 64 GiB | $5.12 |
| 128 GiB | $10.24 |
| Three 32 GiB + four 128 GiB disks (608 GiB) | $48.64 |

Compute plus these full-month disks: **$431.16** at 730 compute hours, or **$101.04** at 100 hours each. No additional IOPS/throughput is provisioned. AMI root disk defaults vary; Terraform should request the recommended capacity explicitly and cannot shrink below the image snapshot size.

### Source and refresh method

- [Official EC2 Ohio regional JSON price catalog](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/AmazonEC2/current/us-east-2/index.json)
- [AWS T3/T3a specifications](https://aws.amazon.com/ec2/instance-types/t3/)
- [EBS pricing](https://aws.amazon.com/ebs/pricing/)
- [AWS pricing calculator](https://calculator.aws/)

In the catalog select the exact instance type, Linux/Windows, shared tenancy, no preinstalled software, used capacity and OnDemand terms. For Windows choose the license-included meter, not BYOL or “without licenses.” For EBS choose ordinary single-AZ gp3 capacity, not multi-AZ or extra performance meters.

## Costs not included

The default empty-network build has an estimated **$0/month baseline resource charge**, excluding usage and account-specific policies. It creates no NAT Gateway, public IP, VM, disk, VPN, paid endpoint, or managed bastion. Applying the compute roots provisions billable VMs, disks and jump-host public IPv4. Internet access and remote entry are not included. Additional traffic, snapshots, backups, paid OS images, logging/security services and taxes can add costs when workloads are introduced.

T3a defaults to Unlimited. Future compute must explicitly choose Standard credit mode to avoid surplus-credit charges; performance then drops when credits are exhausted. These sizes suit intermittent teaching exercises, not sustained heavy analysis or a large SIEM.

## Control spending

Set budget alerts before applying. For later compute, stop EBS-backed EC2 instances between sessions; merely closing SSH/RDP does not stop compute billing. Retained disks and any optional paid networking still cost money. Deploy only the hosts needed for each exercise. Destroy future compute first because its NICs depend on the subnets.

Local LLMs must preserve the AMD size and storage recommendations in [AGENTS.md](../AGENTS.md), and refresh this table when intentionally changing defaults or pricing assumptions.

## Seven-host build (December 6, 2026)

The implemented default inventory is **three Windows Servers, three Rocky Linux VMs and one Windows Server 2022 Desktop Experience jump host**. Multiply the unit prices by actual VM counts and running hours. The network stack still has no NAT; compute adds jump-host public addressing. Four t3a.large Windows VMs plus three t3a.medium Linux VMs total an estimated $382.52/month compute at 730 hours, using the December 5 unit rates. 608 GiB gp3 retained for the full month adds $48.64, for $431.16 before public IPv4, traffic, snapshots, taxes and other services. Auto-assigned public IPv4 is released on stop; there is no Elastic IP. Public IPv4 is billable; public IPv6 has no address charge. See the network cost verification below. A shutdown does not remove OS disks; retained disks remain billable.

Use [compute lifecycle](compute.md) to build only the needed groups, stop/deallocate between sessions, and destroy disposable systems. Compute and storage estimates retain the December 5, 2026 price-check date.

## Network cost verification — December 6, 2026

Reviewed resource declarations in `networking/` and network settings in all three `compute/` roots against provider pricing. **All resources declared in the standalone networking root have no standing resource charge. The complete lab is not a zero-cost network:** the jump-host public IPv4 is billable and traffic can incur usage charges. Free credits are not assumed.

| Configured construct | Charge |
|---|---|
| VPC, three subnets, IPv4/IPv6 ranges | $0 |
| Security groups, default security group and rules | $0 |
| Route tables, routes and subnet associations | $0 |
| Internet gateway | $0 resource charge; transfer separate |
| Ordinary instance network interfaces and private addresses | $0 separate resource charge |
| Jump-host auto-assigned public IPv4 | **$0.005/address-hour**, about **$3.65/730 hours** or **$0.50/100 hours** |
| Jump-host public IPv6 | $0 address charge |

Sources: [VPC pricing](https://aws.amazon.com/vpc/pricing/), [VPC baseline pricing](https://docs.aws.amazon.com/vpc/latest/userguide/what-is-amazon-vpc.html), [internet gateway pricing](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html), [IPv6 address pricing](https://repost.aws/knowledge-center/vpc-optimize-ipv4-usage), and [EC2 data transfer pricing](https://aws.amazon.com/ec2/pricing/on-demand/).

Public IPv4 is released when the instance stops; no Elastic IP is allocated. All three subnets use the same Availability Zone, so private-address traffic between the lab VMs avoids cross-AZ transfer. Internet egress can be billable. Internal hosts have no general internet route.

No managed NAT, load balancer, VPN gateway, managed bastion, peering, paid endpoint, flow-log destination or paid network-monitoring service is declared. This is a source/configuration and published-pricing check, not an audit of deployed resources or an account bill. VM and disk charges are separate.

## Optional Linux VPN bastion

The documented Linux bastion adds one VM using the Linux default size, a 32-GiB disk and a public IPv4 for the WireGuard endpoint. It is not part of the seven-host totals and is not automatically provisioned. Enabling the optional NSG/SG rules and static routes adds no standing network-resource fee; cross-cloud traffic, public IPv4, VM and storage are billable. Tailscale plan eligibility must be checked separately. See [remote access](remote-access.md).
