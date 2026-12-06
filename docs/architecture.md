# Network architecture and compute

[Documentation index](README.md) · [Operations](operations.md)

## Design goal

One independent student/team lab, built from scratch in US East (Ohio), `us-east-2`. The networking root creates networking only; [three compute roots](compute.md) separately create the seven VMs. It does not discover or adopt pre-existing networks. Applying networking alone leaves the subnets empty. Apply compute roots separately to populate them.

| Object | CIDR | Future role |
|---|---|---|
| VPC | `172.17.0.0/16` | Lab boundary |
| external | `172.17.0.0/24` | Bastion and explicitly approved public-facing hosts |
| internal-linux | `172.17.10.0/24` | Linux lab targets |
| internal-windows | `172.17.20.0/24` | Windows lab targets |

All other address ranges remain unallocated. The subnet names are labels; they do not install an OS or enforce which OS can be deployed.

## Routing and access boundaries

The default deployment has no managed NAT or VPN gateway. Azure internal hosts use platform default outbound; AWS internal hosts have no general internet route. External public addresses are supplied by compute, not the network stack.

See [remote access](remote-access.md) for the traffic paths, complete access-rule matrix, credentials, Windows jump-host instructions and optional WireGuard/Tailscale configuration. The optional site link adds routes to the other cloud's nonoverlapping `/16`, preserves source IPs and admits only remote jump-host SSH/RDP. All VPN options default off.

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

Azure uses `172.16.0.0/16`; AWS uses `172.17.0.0/16`. Connect them only through the optional [WireGuard site-to-site add-on](remote-access.md#optional-wireguard-site-to-site-azure--aws). Repeated student labs still need separate routing domains or unique address ranges. Tags identify ownership but do not enforce isolation.

Only external has an IPv6 subnet. Trusted administrator IPv6 prefixes use a separate RDP rule; the internal management paths remain IPv4. See [compute lifecycle](compute.md) for the concrete hosts and addresses.

Optional Linux bastion and cross-cloud management rules are disabled by default. See [remote access](remote-access.md) for the complete rule matrix and configuration; these options provision no Linux VM.
