# Instructions for local LLMs and coding agents

## Scope and defaults

This is a new AWS student security lab. Create only explicitly requested resources. Networking and shared security controls are in `networking/`. Three independent roots exist under `compute/windows-servers`, `compute/rocky-linux`, and `compute/jump-host`, each with its own state and a read-only dependency on networking outputs. Never combine their state or introduce cross-compute dependencies. Do not invent existing infrastructure, credentials, remote URLs, account IDs, or state backends.

- Region: `us-east-2`.
- Network: `172.17.0.0/16`; external `172.17.0.0/24`, Linux `172.17.10.0/24`, Windows `172.17.20.0/24`; leave other address space unallocated.
- Linux bastion and Linux servers: **`t3a.medium`**, AMD x86-64, 2 vCPU, 4 GiB RAM, **32 GiB** OS disk.
- Windows Server and Windows jump host: **`t3a.large`**, AMD x86-64, 2 vCPU, 8 GiB RAM, **128 GiB** OS disk.
- Storage: **encrypted `gp3`, 3,000 IOPS, 125 MiB/s**. No extra data disks by default. Use 64 GiB Linux only when the exercise justifies it.
- Explicitly set EC2 `credit_specification { cpu_credits = "standard" }`. Attach the output role security groups to the appropriate EC2 NICs; only the bastion receives the bastion group. Only the requested jump host gets auto-assigned public IPv4 and IPv6; never allocate an Elastic IP.
- Security rules permit outbound traffic, but private hosts have no general internet path. Do not claim security-group/NSG egress alone provides internet connectivity. Management into Linux/Windows is only from the bastion on TCP 22/3389 respectively. Do not open management to `0.0.0.0/0`.
- Default admin CIDRs are empty. Ask for real trusted CIDRs or leave disabled; never treat documentation example IPs as real inputs.
- Check regional SKU availability and quota before applying compute. Explain a necessary substitution and cost; do not silently change agreed defaults.

## Cost policy

Minimize recurring costs. Do not add managed NAT, additional public IPs beyond the requested jump-host pair, managed bastion/VPN, paid endpoints, paid logging/security services, extra disks, or always-on compute by default. Preserve the agreed AMD VM and disk recommendations; deploy only the hosts needed for an exercise, and stop/deallocate them between sessions. Explain and cost any connectivity addition before implementation. No general private-host internet access is promised by this baseline.

## Workflow and documentation

Read `README.md` and `docs/architecture.md` before changes. Maintain beginner-friendly Windows PowerShell and Linux Bash instructions separately, including expected results, downloads, account prerequisites and cleanup. Label prices as estimates with date, region, currency, runtime and exclusions. Keep this file, README, architecture and pricing consistent.

Run `terraform -chdir=networking fmt -check`, `init -backend=false`, `validate`, and `test` after Terraform changes. Review the diff and secret exclusions before committing. Commit `.terraform.lock.hcl`, but never credentials, `.terraform/`, `.tfvars`, state, binary plans, private keys or cloud CLI caches. Avoid applying or destroying resources unless the user requests cloud execution. Tests and documentation examples must not create billable resources automatically.

The authorized Git remote is `git@github.com:Cloud-lab-2026/Aws-Homelab.git`. Use this destination; do not publish elsewhere. Maintainer Git identity is Chris Krieger <ckriege2@emich.edu>. Do not use extra agents unless requested. Keep a validation record that separates local checks from live deployment evidence.

## Publishing authorization

The maintainer authorized review, fixes and publication to the existing GitHub origin on December 6, 2026. Validate and review before pushing. Student agents must obtain instructor authorization before publishing their own changes; publication never authorizes cloud deployment.

## Compute requirements

Maintain one Server 2019/2022/2025 each, three Rocky Linux 9 VMs, and the approved external jump host. Azure jump is Windows 11 with eligibility confirmation; AWS jump is Windows Server 2022 per user decision. Only external is dual-stack. Preserve network source restrictions (SSH/RDP from jump only) and trusted IPv4/IPv6 admin RDP rules. Keep lifecycle commands documented in docs/compute.md. Azure stop-release deletes only jump public IPs through a reviewed Terraform plan; AWS uses auto-assigned IPv4 released on stop. No automatic cloud deployment or push is authorized by documentation maintenance.

## Optional remote access

Keep the optional Linux bastion as documentation only unless provisioning is explicitly requested. Its private IP ends in `.0.11`; the Windows jump remains `.0.10`. Optional WireGuard and site-to-site rules live in networking and default off. Azure remains 172.16.0.0/16 and AWS is 172.17.0.0/16. Keep all access procedures in docs/remote-access.md. The site link uses preserved source addresses, not SNAT, and permits remote jump-host SSH/RDP only. Cloud apply is not authorized by documentation maintenance. Follow the publishing authorization above.
