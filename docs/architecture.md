# Network architecture and compute

[Documentation index](README.md) · [Operations](operations.md)

## Design goal

One independent student/team lab, built from scratch in US East (Ohio), `us-east-2`. The networking root creates networking only; [three compute roots](compute.md) separately create the seven VMs. It does not discover or adopt pre-existing networks. Applying networking alone leaves the subnets empty. Apply compute roots separately to populate them.

| Object | CIDR | Future role |
|---|---|---|
| VPC | `172.16.0.0/16` | Lab boundary |
| external | `172.16.0.0/24` | Bastion and explicitly approved public-facing hosts |
| internal-linux | `172.16.10.0/24` | Linux lab targets |
| internal-windows | `172.16.20.0/24` | Windows lab targets |

All other address ranges remain unallocated. The subnet names are labels; they do not install an OS or enforce which OS can be deployed.

## Traffic paths

```text
Trusted admin IPv4/IPv6 (RDP only)
          |
          | SSH or RDP, only to the bastion
          v
external subnet: Windows jump host
          |                  |
          | TCP 22           | TCP 3389
          v                  v
internal-linux         internal-windows

Outbound internet:
internal subnets -> local routing only; no general internet egress
external -> Internet Gateway route; no allocated public IPv4
```

All three subnets use one configurable availability zone. Internal subnets share a route table containing only local VPC routing. External retains a default route to the internet gateway, which has no hourly gateway charge. No NAT Gateway or Elastic IP is created and automatic public IPv4 assignment is disabled. An external host without a public address also has no general IPv4 internet connectivity. Adding a public IPv4 later incurs charges and does not give internal hosts internet access.

## Security rules

| Initiator | Destination | Allowed new connection |
|---|---|---|
| `admin_cidrs` / `admin_ipv6_cidrs` | Jump host | TCP 3389 |
| Future bastion | internal-linux | TCP 22 |
| Future bastion | internal-windows | TCP 3389 |
| Any lab role | Internet | Security rules allow outbound traffic; no private-host egress path is provisioned |
| Other hosts/subnets | Internal hosts | No additional inbound allowance |

Rules are stateful: replies to permitted connections do not need separate inbound ephemeral-port rules. The source of internal management rules is the bastion security group, not the entire external CIDR. Attach that group only to the bastion, otherwise other members gain the same access. AWS security groups attach to instance NICs, not subnets. The VPC default group is stripped of its default permissions. The default network ACL is left in place; explicit security groups implement the intended host policy.

`admin_cidrs = []` creates no inbound administrator rule. Populate it only with trusted public ranges. The Windows jump host accepts only administrator RDP; it initiates SSH/RDP internally. No internal public IPs or direct internet-originating management access to internal hosts are planned.

DNS and OS firewall configuration still matter. An AD exercise needs explicitly designed DNS, Kerberos, LDAP, SMB and other domain traffic; this baseline does not yet enable domain joining. ICMP is not opened, so failed ping is not proof that SSH/RDP routing is broken.

## Which security controls belong here?

Shared bastion/Linux/Windows management security groups belong in `networking/`, and their IDs are outputs. Later EC2 configuration attaches them to the correct NICs. Workload-specific groups may live in `compute/`. Permissions from all attached security groups are combined, so an overly broad extra group can defeat the intended restriction.

## Independent compute integration

Use the three independent `compute/` roots documented in [compute lifecycle](compute.md). Pass the output subnet/security IDs as explicit inputs or use an intentionally secured shared-state design. The current local state is not a multi-user state service.

- Linux bastion/server: `t3a.medium`, AMD x86-64, 2 vCPU, 4 GiB, 32 GiB OS disk.
- Windows Server/jump host: `t3a.large`, AMD x86-64, 2 vCPU, 8 GiB, 128 GiB OS disk.
- Storage: encrypted `gp3`, baseline 3,000 IOPS and 125 MiB/s.
- Set `cpu_credits = "standard"` and use the role-specific security groups.
- Select appropriate x86-64 images and verify regional availability/quota; VM recommendations are not deployment-capacity guarantees.

The implemented Windows jump host provides a remote desktop and SSH client. This VM-based design is different from the managed Azure Bastion service; that paid service and its dedicated subnet are not part of this build.

## State and isolation

Each repository is an independent Git repository and Terraform root. A new clone has no knowledge of existing resources until supplied with the correct state/backend. Never run an unconnected second clone against the same intended deployment: it may create duplicates. Terraform state contains ownership mappings and potentially sensitive values, even when no passwords are currently defined.

Both cloud networks use the same `/16`; connecting them or multiple identical student labs requires an explicit addressing/routing redesign. Tags identify ownership but do not enforce tenant isolation.

Only external has an IPv6 subnet. Trusted administrator IPv6 prefixes use a separate RDP rule; the internal management paths remain IPv4. See [compute lifecycle](compute.md) for the concrete hosts and addresses.
