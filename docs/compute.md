# Independent compute stacks

[Documentation index](README.md) · [Network architecture](architecture.md) · [Pricing](pricing.md)

## What each stack creates

| Terraform root | Machines | Network | Default size / OS disk |
|---|---|---|---|
| `networking/` | No VMs | 172.16.0.0/16; three subnets | No NAT or allocated public IP |
| `compute/windows-servers/` | One Server 2019, one Server 2022, one Server 2025; graphical desktop images | internal-windows | t3a.large / 128 GiB gp3 each |
| `compute/rocky-linux/` | rocky01, rocky02, rocky03; Rocky Linux 9 | internal-linux | t3a.medium / 32 GiB gp3 each |
| `compute/jump-host/` | One Windows Server 2022 Desktop Experience | external | t3a.large / 128 GiB gp3 |

The network is a prerequisite, but no compute root depends on another compute root. Each has its own state and lock file. Destroying Rocky does not destroy Windows or the jump host. Build in any order after networking; practical access is easier with the jump host first. There are **seven VMs per cloud** when all defaults are applied.

Each compute root reads `../../networking/terraform.tfstate` through `terraform_remote_state`. Run commands from this repository root with `-chdir` as shown. For a relocated state file, set the root's `network_state_path` to its absolute path. For a remote backend, explicitly adapt the data source rather than pretending a local state copy is current. Read access to a state file exposes its full contents; secure all states. Account/region/tags come from networking, so this build does not silently choose another account.

## Network and access behavior

- Jump host private IPv4: `172.16.0.10`.
- Windows Server addresses: `172.16.20.19`, `.22`, `.25` for 2019/2022/2025.
- Rocky addresses: `172.16.10.11`, `.12`, `.13`.
- Jump host to Linux: TCP 22. Jump host to Windows: TCP 3389. Use **private IPv4** for these connections.
- Inbound jump-host RDP is restricted to networking's `admin_cidrs` (IPv4) and `admin_ipv6_cidrs` (IPv6). At least one trusted range is required for a public jump host. Neither `0.0.0.0/0` nor `::/0` is accepted. SSH server access into the jump host is not opened; it uses an SSH client.
- Only external is dual-stack. Internal hosts have no attached public IPs and no IPv6 assignment. They have no general internet egress because no NAT is provisioned. Package updates and software downloads need an explicit later design; cloud-init does not download packages.
- AWS assigns a global /56 to the VPC and a /64 to external, with an IPv6 default route to the internet gateway. The jump instance requests one IPv6 address.
- The jump host's IPv4/IPv6 must not be treated as stable addresses across a release/recreate. Connecting over IPv6 also requires an IPv6-capable administrator connection and a matching trusted IPv6 prefix.

The public IPs requested for the jump host are an explicit exception to the earlier no-public-IP cost baseline. NAT remains absent. A Windows desktop license is distinct from VM capacity: the user selected Windows Server 2022 for the jump host to avoid Windows 11 BYOL/Dedicated Host cost. Windows Server licensing is included in the instance rate; this configuration does not deploy Windows 11 on AWS.

## 1. Prepare tools and credentials

Complete the [Windows setup](windows-setup.md) or [Linux setup](linux-setup.md). VM deployment needs compute permissions in addition to networking. The original VPC-only permission set is insufficient. Request EC2 launch/terminate/start/stop, AMI discovery, key-pair, volume, network-interface, password-data and tagging permissions in the sandbox. No IAM instance profile is created.

The optional cross-platform lifecycle helper needs **Python 3.9+**: [Windows installer](https://www.python.org/downloads/windows/) or Ubuntu `sudo apt-get install python3`. Verify `python --version` on Windows or `python3 --version` on Linux. Windows setup should add Python to PATH. These scripts call the same cloud CLI and Terraform used in setup; no extra Python packages are required.

For public-key input, create an **RSA** key with `ssh-keygen -t rsa -b 3072 -f PATH_TO_NEW_KEY`. Choose a new filename and protect the private key; never overwrite an existing key. AWS Windows uses RSA to encrypt its generated Administrator password. Use separate keys for Windows password recovery and Rocky administration if desired. A key name in AWS is not the private key.

To SSH *from the jump host*, generate the Rocky SSH key **on the jump host** and supply only its `.pub` contents to the Rocky stack before building it. For example, in jump-host PowerShell:

```powershell
New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
ssh-keygen -t rsa -b 3072 -f "$HOME\.ssh\lab-rocky"
Get-Content "$HOME\.ssh\lab-rocky.pub"
```

Copy only that public text to the Terraform workstation. Do not paste private keys into Terraform, user data, source control or RDP clipboard. The jump host's private key stays there. Independent creation of Rocky remains supported if you supply a suitable public key in advance. Changing an AWS key-pair definition does not reliably rotate an existing guest's authorized keys; rotate inside the guest or intentionally rebuild.

## 2. Apply the network update

Configure trusted ranges in `networking/terraform.tfvars`, then:

```text
terraform -chdir=networking init
terraform -chdir=networking plan -out=network.tfplan
terraform -chdir=networking show network.tfplan
terraform -chdir=networking apply network.tfplan
```

The saved plan executes without another confirmation. The update adds external IPv6 addressing/routing and trusted IPv6 RDP rules. It does not create the jump host or allocate its public IPs. Review changes carefully if an older network already exists. Never delete networking state to work around an update error.

## 3. Verify images before building

Defaults use current image discovery (`latest` in Azure, newest official matching AMI in AWS). Regional availability and subscription permissions have **not** been verified by a live deployment. Pin image versions/AMI IDs after discovery for repeatable classes; image changes can replace machines and erase OS disks.

Read-only examples (replace YEAR with 2019, 2022, or 2025):

```text
aws ec2 describe-images --region us-east-2 --owners amazon --filters "Name=name,Values=Windows_Server-YEAR-English-Full-Base-*" "Name=architecture,Values=x86_64" --query "Images[].{Id:ImageId,Name:Name,Date:CreationDate}" --output table
aws ec2 describe-images --region us-east-2 --owners 792107900819 --filters "Name=name,Values=Rocky-9-EC2-Base-*.x86_64" --query "Images[].{Id:ImageId,Name:Name,Date:CreationDate,Products:ProductCodes}" --output table
aws ec2 describe-instance-type-offerings --region us-east-2 --location-type availability-zone --filters "Name=instance-type,Values=t3a.medium,t3a.large" --output table
```

Use only verified official Rocky publisher images, not similarly named paid third-party products. If an image has Marketplace product codes, review price and accept its subscription terms before launch. The Windows jump uses the same Amazon Server 2022 image family. Set `ami_ids = { "2019" = "ami-...", "2022" = "ami-...", "2025" = "ami-..." }` to pin servers; set `ami_id` to pin Rocky or jump. IDs must belong to Ohio and match the intended OS/architecture. These AMI inputs are deliberate overrides; Terraform cannot infer that an arbitrary supplied ID really contains that OS.

## 4. Set stack inputs

From the repository root, copy each desired stack's `terraform.tfvars.example` to `terraform.tfvars` inside that stack. Examples contain no passwords or keys. Copy only on first setup; preserve existing files afterward.

PowerShell examples:

```powershell
Copy-Item compute/windows-servers/terraform.tfvars.example compute/windows-servers/terraform.tfvars
Copy-Item compute/rocky-linux/terraform.tfvars.example compute/rocky-linux/terraform.tfvars
Copy-Item compute/jump-host/terraform.tfvars.example compute/jump-host/terraform.tfvars
$env:TF_VAR_ssh_public_key = (Get-Content "$HOME\.ssh\lab-key.pub" -Raw).Trim()
```

Bash equivalents:

```bash
cp compute/windows-servers/terraform.tfvars.example compute/windows-servers/terraform.tfvars
cp compute/rocky-linux/terraform.tfvars.example compute/rocky-linux/terraform.tfvars
cp compute/jump-host/terraform.tfvars.example compute/jump-host/terraform.tfvars
export TF_VAR_ssh_public_key="$(cat "$HOME/.ssh/lab-key.pub")"
```

Substitute your actual public-key path. For Rocky, use the public key whose private half will be used on the jump host. Terraform ignores an environment variable if that root has no matching declared variable. The files and environment values are local; `git check-ignore` should confirm variable files are excluded.

## 5. Build each group separately

Run any desired block, after networking. Review each plan before its apply; applying a saved plan executes immediately.

**Windows Server group:**

```text
terraform -chdir=compute/windows-servers init
terraform -chdir=compute/windows-servers plan -out=build.tfplan
terraform -chdir=compute/windows-servers show build.tfplan
terraform -chdir=compute/windows-servers apply build.tfplan
terraform -chdir=compute/windows-servers output
```

**Rocky group:**

```text
terraform -chdir=compute/rocky-linux init
terraform -chdir=compute/rocky-linux plan -out=build.tfplan
terraform -chdir=compute/rocky-linux show build.tfplan
terraform -chdir=compute/rocky-linux apply build.tfplan
terraform -chdir=compute/rocky-linux output
```

**External jump host:**

```text
terraform -chdir=compute/jump-host init
terraform -chdir=compute/jump-host plan -out=build.tfplan
terraform -chdir=compute/jump-host show build.tfplan
terraform -chdir=compute/jump-host apply build.tfplan
terraform -chdir=compute/jump-host output
```

Each block affects only that root's state/resources. `enabled_servers` can select a subset in the internal roots, for example `enabled_servers = ["2019"]` or `["rocky01", "rocky03"]`. Removing a key from an existing deployment **destroys that VM and its OS disk**, so inspect the plan. Do not use `-target` as a normal lifecycle shortcut.

## 6. Connect and verify

Use the jump's current public IPv4 for RDP (`mstsc /v:ADDRESS` on Windows), or bracket the IPv6 literal (`mstsc /v:[IPv6_ADDRESS]`). Your public source must match the trusted networking input; default empty CIDR lists intentionally block public jump deployment.

AWS generates each Windows VM's Administrator password. Retrieve it using that stack's instance ID and the corresponding RSA private key, kept on your workstation:

```text
aws ec2 get-password-data --region us-east-2 --instance-id REPLACE_INSTANCE_ID --priv-launch-key PATH_TO_PRIVATE_KEY
```

Wait several minutes for first-boot EC2Launch initialization if PasswordData is empty. Run this in a private terminal; the decrypted password is sensitive and must not be logged or committed. The jump's startup script enables RDP and installs OpenSSH Client through Windows servicing; its public connection supports the download. Internal Windows scripts do not fetch packages. Diagnose startup logs if client installation fails; RDP configuration runs first.

From the jump host:

```powershell
Test-NetConnection 172.16.10.11 -Port 22
Test-NetConnection 172.16.20.19 -Port 3389
ssh rocky@172.16.10.11
mstsc /v:172.16.20.19
```

Repeat for all six internal addresses. Use the SSH key generated on the jump; the AWS Rocky default account is `rocky`, Azure uses `labadmin`. Confirm each OS version (`Get-ComputerInfo` or `cat /etc/rocky-release`). Test that a non-jump host cannot initiate internal SSH/RDP. Do not expect general internet access from the internal AWS hosts: no NAT was added. Windows activation/updates may require additional connectivity; test activation and document any missing dependency before class.

## 7. Stop, start and inspect without destroying disks

From the repository root, use `python` on Windows and `python3` on Linux. These commands operate only on the IDs recorded in the selected state:

```text
python scripts/lab.py stop windows-servers
python scripts/lab.py stop rocky-linux
python scripts/lab.py stop jump-host
python scripts/lab.py start windows-servers
python scripts/lab.py start rocky-linux
python scripts/lab.py start jump-host
python scripts/lab.py status jump-host
```

Optional single-host example: `python scripts/lab.py stop windows-servers --host 2019`, or `python scripts/lab.py start rocky-linux --host rocky02`. Replace `python` with `python3` on Linux. Stop/start do not intentionally destroy VMs or OS disks. The helper verifies the AWS account and explicitly scopes Azure commands to the state subscription. Normal `stop` waits for EC2 stopped state; automatically assigned IPv4 is released.

### AWS public-IP behavior

The jump uses an **auto-assigned public IPv4**, not an Elastic IP. `stop` releases that IPv4; `start` assigns a new one. IPv6 normally remains assigned. `instance_initiated_shutdown_behavior = "stop"` also makes a normal guest shutdown stop the instance rather than terminate it. Reboot does not release IPv4. See [AWS stop/start behavior](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/how-ec2-instance-stop-start-works.html).

After a CLI stop/start, Terraform outputs may still contain the old address until state refresh. Use the helper's `status jump-host` (live API), or run `terraform -chdir=compute/jump-host apply -refresh-only` and review it before reading outputs. No Elastic IP or paid NAT resource is added.

Retained disks continue to cost money when VMs are stopped. Destroying a VM deletes its Terraform-managed OS disk in this configuration; back up any lab work first. Closing RDP/SSH does not stop a VM.

## 8. Destroy one group

**Windows Server group only:**

```text
terraform -chdir=compute/windows-servers plan -destroy -out=destroy.tfplan
terraform -chdir=compute/windows-servers show destroy.tfplan
terraform -chdir=compute/windows-servers apply destroy.tfplan
```

**Rocky group only:**

```text
terraform -chdir=compute/rocky-linux plan -destroy -out=destroy.tfplan
terraform -chdir=compute/rocky-linux show destroy.tfplan
terraform -chdir=compute/rocky-linux apply destroy.tfplan
```

**Jump host only:**

```text
terraform -chdir=compute/jump-host plan -destroy -out=destroy.tfplan
terraform -chdir=compute/jump-host show destroy.tfplan
terraform -chdir=compute/jump-host apply destroy.tfplan
```

All three leave networking and the other compute stacks intact. Destroy **all compute roots first** before destroying `networking/`. A jump-host rebuild also destroys its local SSH private key unless you backed it up securely; plan how Rocky access will be restored. Never delete state as a cleanup method.
