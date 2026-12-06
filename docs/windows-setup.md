# Windows setup: clean workstation to AWS lab

[Documentation index](README.md) · [Prerequisites](prerequisites.md)

This page covers the **network stack**. For the seven VMs, independent compute states, stop/start and IP release, use [compute lifecycle](compute.md).

Use Windows 11 x64 and **PowerShell**, not Command Prompt or Git Bash. These are commands to run on your workstation; the cloud VM operating systems are independent. Read [account and billing prerequisites](prerequisites.md) first. Stop at any failed command and use [troubleshooting](troubleshooting.md).

## 1. Install Git

Download [Git for Windows](https://git-scm.com/download/win), run the installer, and select the option that makes Git available from the command line and third-party software. Keep Git Credential Manager enabled for HTTPS authentication. Close and reopen PowerShell.

```powershell
git --version
```

Expect `git version ...`. Git commit identity is separate from cloud sign-in and Git hosting authentication. Set it for this repository after cloning rather than changing other projects' identities.

## 2. Install Terraform

1. Open [HashiCorp's Terraform download page](https://developer.hashicorp.com/terraform/install).
2. Select Windows **AMD64** for an x64 workstation (works with both Intel and AMD CPUs). Use ARM64 only for an ARM workstation. Choose a stable Terraform 1.x release at least 1.9.
3. Download the ZIP and its release checksum list. In PowerShell run `Get-FileHash "C:\path\to\downloaded.zip" -Algorithm SHA256`, substituting the real path, and compare it to the matching archive entry in the official checksum list.
4. In File Explorer, extract `terraform.exe` into `%LOCALAPPDATA%\Programs\Terraform`. Create the directory if needed; the executable should be directly inside it.
5. Search Windows for **Edit environment variables for your account**. Edit the user `Path`, add `%LOCALAPPDATA%\Programs\Terraform`, save, and close/reopen PowerShell. Do not replace existing Path entries.

```powershell
terraform version
Get-Command terraform
```

Expect Terraform 1.x and the executable path you installed. A new workstation needs no Terraform account or license key for this local CLI workflow.

## 3. Install the cloud CLI

Download and run the [AWS CLI v2 Windows MSI](https://awscli.amazonaws.com/AWSCLIV2.msi), then follow its installer prompts. See [official installation requirements](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html). Close and reopen PowerShell, then run `aws --version`; expect output beginning `aws-cli/2`.

## Remote clients and lifecycle tools

On the workstation, check `Get-Command ssh, ssh-keygen, mstsc`. Windows 11 includes the RDP client (`mstsc`). If OpenSSH Client is missing, open **PowerShell as Administrator**, run the command below, then return to an ordinary PowerShell window:

```powershell
Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0
```

See [Microsoft OpenSSH installation](https://learn.microsoft.com/en-us/windows-server/administration/openssh/openssh_install_firstuse). Install **the client**, not an SSH server on your workstation. Installation needs Windows Update access or school-provided feature media.

Install Python 3.9 or newer from the [official Windows downloads](https://www.python.org/downloads/windows/) for the stop/start helper. Enable its PATH option if offered, reopen PowerShell and run `python --version`. If your installation exposes only `py -3`, use that in place of `python` in helper commands. The helper requires no additional Python packages.

## 4. Sign in and verify the destination account

Use the IAM Identity Center details prepared in [prerequisites](prerequisites.md):

```powershell
aws configure sso --profile security-lab
```

Answer the prompts:

| Prompt | Enter |
|---|---|
| SSO session name | `security-lab` |
| SSO start URL | Your actual access portal URL |
| SSO region | Region hosting your Identity Center directory |
| Registration scopes | Accept `sso:account:access` |
| Account and role | Your assigned sandbox account and role |
| Default client region | `us-east-2` |
| Default output | `json` |

Complete browser sign-in/MFA, then:

```powershell
aws sso login --profile security-lab
$env:AWS_PROFILE = "security-lab"
aws sts get-caller-identity
```

Expect JSON with `Account`, `Arn` and `UserId`. Confirm the account is your sandbox. Copy the 12-digit Account into `terraform.tfvars` later. `AWS_PROFILE` applies to this PowerShell session; set it again in new terminals. CLI configuration and cached SSO tokens live under your user profile's `.aws` directory. Never copy them into Git. If the school supplied temporary environment credentials instead, follow its instructions and confirm identity with the same STS command; avoid mixing credential methods.

## 5. Clone the repository

Use the HTTPS GitHub URL below. A private repository also requires hosting access; authenticate using Git Credential Manager/browser login or the host's supported token prompt. Never embed a token in the URL.

```powershell
New-Item -ItemType Directory -Force "$HOME\Source" | Out-Null
Set-Location "$HOME\Source"
$LabRepoUrl = "https://github.com/Cloud-lab-2026/Aws-Homelab.git"
git clone $LabRepoUrl terraform-aws-security-lab
Set-Location terraform-aws-security-lab
git status
git remote -v
git config user.name "Your Name"
git config user.email "you@example.edu"
```

Expect a clean working tree and the correct origin URL. Replace the identity examples with your own details.

## 6. Create your local variable file

```powershell
Set-Location networking
Copy-Item terraform.tfvars.example terraform.tfvars
notepad terraform.tfvars
```

Do not overwrite an existing local variable file on later runs. In Notepad replace `account_id` with your actual 12-digit sandbox account ID, set `owner` and a unique `lab_name`, and retain the default region. Leave `admin_cidrs = []` for no inbound management, or supply your trusted public IPv4 `/32`. Save as `terraform.tfvars`, not `terraform.tfvars.txt`.

## 7. Check files before deployment

```powershell
Get-ChildItem
git check-ignore terraform.tfvars
git status --short
```

Expect `terraform.tfvars` to be ignored. It must not appear as a file to commit. No credentials belong in that file. Provider authentication comes from the AWS CLI SSO profile.

## 8. Initialize and validate Terraform

Run these commands from the repository's `networking` directory:

```powershell
terraform init
terraform fmt -check
terraform validate
```

- `init` downloads the provider selected by `.terraform.lock.hcl` and initializes the local backend. Expect **Terraform has been successfully initialized!** It does not create cloud resources.
- `fmt -check` checks formatting. A clean result has no filenames and exits successfully. Run `terraform fmt` only when you intentionally want to format edits.
- `validate` checks configuration structure. Expect **Success! The configuration is valid.** It does not prove cloud permissions or connectivity.

These commands run inside `networking/`. Later compute instructions run from the repository root with `terraform -chdir=...`; the root itself contains no Terraform configuration. Keep the committed lock file; do not delete it to work around a provider error.

## 9. Preview and deploy intentionally

```powershell
terraform plan -out=lab.tfplan
terraform show lab.tfplan
```

Review every resource and the account/region. Expect the network, three subnets, routing and security controls; **no NAT Gateway, allocated public IP, VMs or disks**. A fresh build should not destroy unrelated resources. A plan is not a deployment. Binary plan files may contain sensitive values and are ignored by Git.

Only when ready to create the reviewed lab resources:

```powershell
terraform apply lab.tfplan
terraform output
```

**Applying a saved plan executes immediately without another yes/no prompt.** Review before running it. Expect **Apply complete!** and network/security IDs. Save state securely in place; do not delete or commit it. Confirm the network in the cloud console using [operations](operations.md). You cannot test SSH/RDP or host egress yet because the networking root alone creates no hosts.

## 10. Continue to the seven VMs

The network is ready; do **not** destroy it if you want to build the VMs. Return to the repository root:

```text
cd ..
```

Continue with the [first complete build checklist](first-build.md), starting at **Prepare compute inputs**. Keep the same terminal so its cloud profile/subscription context remains available. The default empty administrator CIDRs block public jump-host deployment: set a real trusted source as directed in the checklist.

## 11. End the lab and return later

When the cloud network is no longer needed, destroy any compute stacks first using [compute cleanup](compute.md#8-destroy-one-group). Return to `networking/` before running the following network teardown commands:

```powershell
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Review that the plan targets only your lab. Then run `terraform apply destroy.tfplan` to execute the reviewed teardown. Closing your terminal does not remove resources. See [cleanup and state handling](operations.md).

To update code later, return to the repository root, run `git status`, and then `git pull --ff-only`. Preserve local changes and `networking` state. Run `terraform init` and review a fresh plan after pulling.
