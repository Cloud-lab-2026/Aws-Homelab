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
| OpenSSH client | `ssh` and `ssh-keygen` for Linux administration and keys | Installed in the OS setup walkthrough |
| RDP client | Windows Remote Desktop or Linux Remmina | Installed in the OS setup walkthrough |
| Python | 3.9+ for stop/start/status helper | [Python downloads](https://www.python.org/downloads/) |
| Text editor | Notepad or any editor that saves plain UTF-8 text | [Optional VS Code](https://code.visualstudio.com/download) |

Use official downloads; avoid third-party repackaged installers. Terraform downloads its provider during `init`; no separate provider installer is needed.

## 3. Obtain a cloud account and permissions

For a school-managed lab, request a dedicated sandbox AWS account and an IAM Identity Center assignment from your instructor. For a personal lab, follow [Create an AWS account](https://docs.aws.amazon.com/accounts/latest/reference/sign-up-for-aws.html) (use the [AWS signup page](https://portal.aws.amazon.com/billing/signup) if that documentation path changes), complete billing enrollment, and enable MFA on the root account. Do not use root credentials for Terraform.

For a new standalone setup, the account administrator can follow [Enable IAM Identity Center](https://docs.aws.amazon.com/singlesignon/latest/userguide/get-set-up-for-idc.html), create an organization instance if required, create a user, and assign that user a permission set for the sandbox account. Use an organization instance with AWS account access, not an application-only account instance. For the network-only build, a sandbox permission set based on AWS's **AmazonVPCFullAccess** managed policy is a practical starting point; your instructor may replace it with a narrower policy. Later EC2 deployment requires additional permissions.

Record the access portal/start URL, Identity Center region, 12-digit sandbox account ID and assigned role/permission-set name. The Identity Center region can differ from the lab's `us-east-2` region. The OS guides use browser-based SSO and temporary credentials. If a classroom platform supplies temporary credentials instead, use its documented CLI export procedure, including the session token; do not create long-lived access keys just to follow this guide.

Create a cost budget in **Billing and Cost Management → Budgets** and enable notifications. Budgets are alerts, not automatic spending caps. Check permissions and quotas for VPC, subnets, route tables, internet gateways, security groups and tags, plus availability-zone discovery. This build does not create IAM users or policies.

## Required AWS compute quota and permissions

Seven default VMs × 2 vCPUs = **14 standard On-Demand vCPUs in US East (Ohio), `us-east-2`**. The optional Linux VPN bastion would increase this to 16. T3a Linux and Windows both count toward **Running On-Demand Standard (A, C, D, H, I, M, R, T, Z) instances**, not the Spot quota.

1. Open **AWS Console → Service Quotas → AWS services → Amazon Elastic Compute Cloud (Amazon EC2)** in **Ohio**.
2. Find that Standard On-Demand quota and inspect the applied limit and current utilization.
3. If available capacity is below 14, choose **Request increase at account level**, enter a total limit of 14 plus other existing usage, and submit. Keep a higher existing limit; do not reduce it.
4. Wait for approval before building all seven VMs. Approval does not guarantee capacity for the chosen instance type/AZ. Request help from the instructor if your sandbox forbids quota requests.

After CLI sign-in, this read-only command lists the exact quota names and current limits:

```text
aws service-quotas list-service-quotas --service-code ec2 --region us-east-2 --query "Quotas[?contains(QuotaName, 'Running On-Demand Standard')].{Name:QuotaName,Limit:Value,Code:QuotaCode}" --output table
```

Sources: [EC2 quota categories](https://docs.aws.amazon.com/ec2/latest/instancetypes/ec2-instance-quotas.html) and [requesting quota increases](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/ec2-resource-limits.html). No quota request is performed by Terraform.

For the **complete** lab, the sandbox role must cover VPC resources, EC2 images and instances, NICs, EBS volumes, key pairs, tags, start/stop/terminate, and `ec2:GetPasswordData`. A dedicated teaching account may use instructor-approved `AmazonEC2FullAccess`; it is broad, so use a narrower school policy when available. The network-only `AmazonVPCFullAccess` policy is not sufficient for the full lab. Quota management and Marketplace subscriptions may need separate instructor permissions. Terraform creates no IAM roles or instance profiles.

### New personal account: finish Identity Center setup

The account administrator performs this once; students with a supplied sandbox skip it. In the [IAM Identity Center console](https://console.aws.amazon.com/singlesignon/), enable an organization instance for AWS account access, choose the directory region, and use the built-in directory unless the school supplies another identity source. Under **Users**, add the student with their own email and have them accept the invitation/set up MFA. Under **Permission sets**, create the instructor-approved lab permission set. Under **AWS accounts**, select the sandbox account, choose **Assign users or groups**, select the student and that permission set, then submit. Confirm the account and role appear in the student's access portal before using `aws configure sso`.

Follow AWS's [user setup walkthrough](https://docs.aws.amazon.com/singlesignon/latest/userguide/quick-start-default-idc.html) and [account assignment instructions](https://docs.aws.amazon.com/singlesignon/latest/userguide/assignusers.html). Do not grant every student access to the organization's management account. School-provided temporary credentials are also supported: use the school's session-token procedure instead of creating another account or identity system.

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

## GitHub access before cloning

Public repositories can be cloned without signing into GitHub. If the instructor keeps this repository private, first create/sign into your own GitHub account, accept the repository/organization invitation and confirm you can open the repository in your browser. Git credentials are separate from Azure/AWS credentials.

On Windows, Git Credential Manager normally opens browser authentication. On Linux with no credential helper, HTTPS Git can prompt for a username and password: enter your GitHub username and a repository-authorized personal access token **as the password**, not your GitHub account password. Create a fine-grained token through GitHub **Settings → Developer settings → Personal access tokens → Fine-grained tokens**, select the authorized resource owner and this repository, and request read access to repository contents for cloning; the organization may require approval. Use the school's approved method if tokens are restricted. Never put tokens in a clone URL, command history, Terraform or a plaintext credential store. See [GitHub authentication documentation](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/about-authentication-to-github).
