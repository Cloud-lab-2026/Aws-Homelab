# Prerequisites and account preparation

[Documentation index](README.md) · [Windows](windows-setup.md) · [Linux](linux-setup.md)

## 1. Prepare a workstation

Use a supported Windows 11 x64 workstation with PowerShell, or Ubuntu 24.04 LTS x86-64 with Bash and `sudo`. ARM64 workstations need ARM64 tool downloads even though the cloud VMs are AMD x86-64. Reserve several GiB of local disk for provider plugins and tools. A browser, internet access, a text editor, and permission to install software are required. No local hypervisor or Docker is needed.

The full Linux command sequence targets Ubuntu. Other distributions must use their matching vendor installation instructions; do not paste `apt` commands into Fedora, Rocky or Arch. WSL users follow Linux instructions entirely inside WSL, with separate CLI credentials and working directory.

## 2. Download sources

| Tool | Required version / purpose | Official source |
|---|---|---|
| Git | Current supported release; downloads code and tracks changes | [Git downloads](https://git-scm.com/downloads) |
| Terraform CLI | `>= 1.9.0, < 2.0.0`; installs providers and manages infrastructure | [HashiCorp install/downloads](https://developer.hashicorp.com/terraform/install) |
| AWS CLI | Version 2; authenticates to your cloud account | [AWS install guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) |
| Text editor | Notepad or any editor that saves plain UTF-8 text | [Optional VS Code](https://code.visualstudio.com/download) |

Use official downloads; avoid third-party repackaged installers. Terraform downloads its provider during `init`; no separate provider installer is needed.

## 3. Obtain a cloud account and permissions

For a school-managed lab, request a dedicated sandbox AWS account and an IAM Identity Center assignment from your instructor. For a personal lab, follow [Create an AWS account](https://docs.aws.amazon.com/accounts/latest/reference/sign-up-for-aws.html) (use the [AWS signup page](https://portal.aws.amazon.com/billing/signup) if that documentation path changes), complete billing enrollment, and enable MFA on the root account. Do not use root credentials for Terraform.

For a new standalone setup, the account administrator can follow [Enable IAM Identity Center](https://docs.aws.amazon.com/singlesignon/latest/userguide/get-set-up-for-idc.html), create an organization instance if required, create a user, and assign that user a permission set for the sandbox account. Use an organization instance with AWS account access, not an application-only account instance. For the network-only build, a sandbox permission set based on AWS's **AmazonVPCFullAccess** managed policy is a practical starting point; your instructor may replace it with a narrower policy. Later EC2 deployment requires additional permissions.

Record the access portal/start URL, Identity Center region, 12-digit sandbox account ID and assigned role/permission-set name. The Identity Center region can differ from the lab's `us-east-2` region. The OS guides use browser-based SSO and temporary credentials. If a classroom platform supplies temporary credentials instead, use its documented CLI export procedure, including the session token; do not create long-lived access keys just to follow this guide.

Create a cost budget in **Billing and Cost Management → Budgets** and enable notifications. Budgets are alerts, not automatic spending caps. Check permissions and quotas for VPC, subnets, route tables, internet gateways, security groups and tags, plus availability-zone discovery. This build does not create IAM users or policies.

## 4. Obtain these values

| Value | Where it comes from |
|---|---|
| Repository clone URL | `https://github.com/Cloud-lab-2026/Aws-Homelab.git` (HTTPS); see the README for the SSH alternative |
| Cloud account ID | 12-digit account ID from `aws sts get-caller-identity` |
| `owner` | Your student/team identifier |
| `lab_name` | Unique label, 3–24 lowercase letters/digits/hyphens, starting with a letter |
| `admin_cidrs` | Your trusted public IPv4 address with `/32`; empty is acceptable for network-only deployment |

Your private laptop address (for example `192.168.1.20`) is not your public administrator IP. Ask your instructor or network administrator for the correct egress IP, especially when using a VPN. `203.0.113.10/32` in examples is documentation-only. Management CIDRs must be `/24` or narrower; prefer `/32`.

## 5. Understand the boundaries

Azure uses `172.16.0.0/16` and AWS uses `172.17.0.0/16`. The optional [WireGuard add-on](remote-access.md#optional-wireguard-site-to-site-azure--aws) connects them. Use separate state and unique names per student; repeated copies still need nonoverlapping ranges if interconnected.

Only perform security exercises against systems you own or have permission to test. The initial configuration creates empty subnets, with no vulnerable services or remote logins deployed.

## Compute prerequisites

The original network role does not automatically cover VM deployment. See [compute preparation](compute.md) for compute permissions, Windows licensing, image availability/Marketplace terms, SSH keys, administrator CIDRs for both IP families, and Python for lifecycle commands. These are verified before deployment, not assumed from schema validation.

Optional Linux bastion and cross-cloud management rules are disabled by default. See [remote access](remote-access.md) for the complete rule matrix and configuration; these options provision no Linux VM.
