# Linux setup: clean workstation to AWS lab

[Documentation index](README.md) · [Prerequisites](prerequisites.md)

The complete command path below targets **Ubuntu 24.04 LTS x86-64 with Bash** and a user with `sudo`. First read the cloud account and billing [prerequisites](prerequisites.md). For another distribution, use the linked vendor installer for that distribution before resuming at authentication. No existing tool installation is assumed.

## 1. Identify the machine and install prerequisites

```bash
cat /etc/os-release
uname -m
sudo apt-get update
sudo apt-get install -y git curl unzip gnupg ca-certificates lsb-release less groff nano
git --version
```

Expect Ubuntu and `x86_64` for this exact path. `aarch64` requires ARM64 downloads. `apt-get update` refreshes the package index; the next command installs Git and download/signature tools. It does not upgrade the whole system. Stop if package installation fails.

## 2. Install Terraform from HashiCorp's signed repository

```bash
sudo install -m 0755 -d /usr/share/keyrings
lab_key_dir=$(mktemp -d)
curl -fsSL https://apt.releases.hashicorp.com/gpg -o "$lab_key_dir/hashicorp.asc"
gpg --show-keys --fingerprint "$lab_key_dir/hashicorp.asc"
```

Compare the signing-key fingerprint with [HashiCorp's official install instructions](https://developer.hashicorp.com/terraform/install) before continuing. Then:

```bash
gpg --dearmor < "$lab_key_dir/hashicorp.asc" | sudo tee /usr/share/keyrings/hashicorp-archive-keyring.gpg > /dev/null
printf 'deb [arch=%s signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com %s main\n' "$(dpkg --print-architecture)" "$(lsb_release -cs)" | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update
sudo apt-get install -y terraform
terraform version
command -v terraform
```

Expect Terraform **1.x, at least 1.9.0**. These commands register HashiCorp's repository with a scoped signing key and install its CLI. Do not change the Ubuntu codename to force an unsupported repository. Use the official binary download path if your distribution is unsupported.

For Fedora/Rocky/RHEL, use the matching RPM instructions on the same HashiCorp page and install Git with `dnf`. For Arch-based systems, consult your distribution's package documentation. Resume only after `git --version` and `terraform version` succeed.

## 3. Install the cloud CLI

Use the official bundled installer. These commands download the x86-64 package; on `aarch64`, substitute `awscli-exe-linux-aarch64.zip`. Do not run an x86-64 installer on an ARM workstation.

```bash
lab_install_dir=$(mktemp -d)
cd "$lab_install_dir"
curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o awscliv2.zip
```

Verify the installer before running it:

1. Open the **signature verification** section of [AWS's install guide](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html).
2. Copy the entire published PGP public-key block, including its BEGIN/END lines. Run `nano aws-cli-public-key.asc` in the temporary directory, paste that block, save with Ctrl+O then Enter, and exit with Ctrl+X.
3. Import and inspect the key, then download the signature:

```bash
gpg --import aws-cli-public-key.asc
gpg --show-keys --fingerprint aws-cli-public-key.asc
curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip.sig -o awscliv2.zip.sig
gpg --verify awscliv2.zip.sig awscliv2.zip
```

For ARM, change the signature URL to match the ARM archive. Compare the key fingerprint with AWS's guide and require a good signature. A notice that the key is not locally certified is different from a bad signature; fingerprint verification establishes that you selected AWS's key. Stop on a signature mismatch. Then install:


```bash
unzip awscliv2.zip
sudo ./aws/install
aws --version
cd "$HOME"
```

Expect `aws-cli/2...`. The installer creates `/usr/local/bin/aws`. This is a first installation; use the official update instructions on an already configured workstation. The temporary directory holds only installer files, not lab state.

## 4. Authenticate and verify the destination

```bash
aws configure sso --profile security-lab
```

Use `security-lab` for the SSO session name, your actual portal URL and Identity Center region, the default `sso:account:access` scope, your assigned sandbox account/role, `us-east-2` for the client region, and `json` output. Identity Center's region need not be Ohio. Complete browser login/MFA.

```bash
aws sso login --profile security-lab
export AWS_PROFILE=security-lab
aws sts get-caller-identity
```

Expect `Account`, `Arn` and `UserId`; verify the sandbox account and record its 12-digit ID. Export `AWS_PROFILE` again in each new shell. AWS stores configuration and SSO token caches under `~/.aws`; never commit them. For an instructor-provided temporary credential session, use its procedure including `AWS_SESSION_TOKEN`, instead of mixing it with this SSO profile.

## 5. Clone the repository

Obtain the real clone URL after publication. The placeholder below will not work. For a private repository, use the host's supported credential helper or SSH key setup; do not put tokens in command history, URLs or a plaintext Git credential store.

```bash
mkdir -p "$HOME/Source"
cd "$HOME/Source"
lab_repo_url='REPLACE_WITH_AWS_REPOSITORY_CLONE_URL'
git clone "$lab_repo_url" terraform-aws-security-lab
cd terraform-aws-security-lab
git status
git remote -v
git config user.name 'Your Name'
git config user.email 'you@example.edu'
```

Expect a clean working tree and the correct origin URL. Set your real Git identity; it labels commits and does not authenticate you. If your instructor supplies this repository as a local folder before publication, skip cloning and `cd` to that folder instead. No origin is expected in a local-only build.

## 6. Create the local variables

```bash
cd networking
umask 077
cp terraform.tfvars.example terraform.tfvars
nano terraform.tfvars
```

On later runs, edit the existing file instead of overwriting it. Replace `account_id` with the 12-digit sandbox account ID. Set `owner`, choose a unique `lab_name`, and keep the documented region. Keep `admin_cidrs = []` or enter your actual trusted public IPv4 CIDR. In Nano use Ctrl+O, Enter to save, then Ctrl+X to exit.

## 7. Confirm the local file is ignored

```bash
git check-ignore terraform.tfvars
git status --short
```

Expect the filename from `check-ignore` and no tracked variable file. `umask 077` limits newly created files to your user. Never store cloud credentials in Terraform inputs or commit state.

## 8. Initialize and validate Terraform

Run these commands from the repository's `networking` directory:

```bash
terraform init
terraform fmt -check
terraform validate
```

- `init` downloads the provider selected by `.terraform.lock.hcl` and initializes the local backend. Expect **Terraform has been successfully initialized!** It does not create cloud resources.
- `fmt -check` checks formatting. A clean result has no filenames and exits successfully. Run `terraform fmt` only when you intentionally want to format edits.
- `validate` checks configuration structure. Expect **Success! The configuration is valid.** It does not prove cloud permissions or connectivity.

Do not run Terraform from the repository root: the configuration is in `networking/`. Keep the committed lock file; do not delete it to work around a provider error.

## 9. Preview and deploy intentionally

```bash
terraform plan -out=lab.tfplan
terraform show lab.tfplan
```

Review every resource and the account/region. Expect new networking resources, NAT, a public IP, and security controls; **no VMs or disks**. A fresh build should not destroy unrelated resources. A plan is not a deployment. Binary plan files may contain sensitive values and are ignored by Git.

Only when ready to incur the documented charges:

```bash
terraform apply lab.tfplan
terraform output
```

**Applying a saved plan executes immediately without another yes/no prompt.** Review before running it. Expect **Apply complete!** and network/security IDs. Save state securely in place; do not delete or commit it. Confirm the network in the cloud console using [operations](operations.md). You cannot test SSH/RDP or host egress yet because this build creates no hosts.

## 10. End the lab and return later

When the cloud network is no longer needed, preview teardown:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Review that the plan targets only your lab. Then run `terraform apply destroy.tfplan` to execute the reviewed teardown. NAT and public IP charges continue until their resources are removed; closing your terminal does not stop them. See [cleanup and state handling](operations.md).

To update code later, return to the repository root, run `git status`, and then `git pull --ff-only` after the real remote exists. Preserve local changes and `networking` state. Run `terraform init` and review a fresh plan after pulling. If the repository is still local-only, there is no remote to pull from.
