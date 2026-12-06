# Operations, verification and cleanup

[Documentation index](README.md) · [Troubleshooting](troubleshooting.md)

## Understand each command before running it

These examples assume the shell is in `networking/`. Run sign-in/account verification from your OS setup guide first.

| Command | Meaning | Expected result / limitation |
|---|---|---|
| `git status` | Inspect local code changes | Shows branch and changes; does not contact the cloud |
| `git pull --ff-only` | Fetch published updates without creating a merge commit | Needs an actual configured remote; preserve local edits first |
| `terraform init` | Install locked providers and initialize state backend | No cloud resources created |
| `terraform fmt -check` | Check formatting | Exit 0 with no filenames when clean |
| `terraform validate` | Check configuration against provider schema | Does not validate credentials, costs or live reachability |
| `terraform plan -out=lab.tfplan` | Read cloud state and preview changes | No intended resource mutations; saves a sensitive binary plan |
| `terraform show lab.tfplan` | Inspect that saved proposal | `+` means create, `~` update, `-` destroy, `-/+` replacement |
| `terraform apply lab.tfplan` | Execute the reviewed plan | Executes the proposed changes; no additional confirmation for saved plans |
| `terraform output` | Show exported resource IDs | Supplies identifiers for later compute; not a connectivity test |
| `terraform state list` | Show resources tracked by this state | Do not edit/delete state to fix ordinary errors |
| `terraform plan` | Compare code, state and cloud | After a successful unchanged deployment, expect “No changes” |

For a first deployment, inspect the plan for the new lab name, three expected CIDRs, security rules, no NAT/public IP allocation and the correct region. No plan output should be treated as permission to operate in a different account.

## Verify a deployed network

Run `aws sts get-caller-identity` to reconfirm the account. In AWS Console select **Ohio/us-east-2** and locate the VPC identified by `terraform output -raw vpc_id`:

1. Confirm its `/16`, DNS settings and exactly three subnets with the expected CIDRs and the same AZ.
2. Confirm external's default route points to the internet gateway.
3. Confirm both internal subnets use the internal route table and have no internet default route.
4. Confirm there is no lab NAT Gateway or Elastic IP, and subnet public-IP auto-assignment is disabled.
5. Inspect the three role security groups. Linux SSH and Windows RDP must reference the bastion group's ID; the default group should have no rules.

Read-only CLI examples (replace the VPC placeholder; use your authenticated profile):

```text
aws ec2 describe-subnets --region us-east-2 --filters "Name=vpc-id,Values=REPLACE_WITH_VPC_ID"
aws ec2 describe-route-tables --region us-east-2 --filters "Name=vpc-id,Values=REPLACE_WITH_VPC_ID"
aws ec2 describe-nat-gateways --region us-east-2 --filter "Name=vpc-id,Values=REPLACE_WITH_VPC_ID"
aws ec2 describe-security-groups --region us-east-2 --filters "Name=vpc-id,Values=REPLACE_WITH_VPC_ID"
```

Run `terraform plan` after inspection. An unchanged plan and correct console associations establish configuration consistency, not end-to-end host connectivity.

## Connectivity checks after compute is added

There are no hosts now, so these are future acceptance checks, not commands to run against imaginary IPs. Supply actual host IPs and keys from the future compute configuration. The baseline provides no workstation-to-bastion connection path; arrange that explicitly before attempting remote login. The public-IP tunnel example below applies only if such access is added later.

- General internet access from private hosts is not an acceptance criterion for this cost-minimal baseline. Only after an explicit connectivity addition, test Linux with `curl -I https://example.com` or Windows with `Test-NetConnection example.com -Port 443`.
- From the bastion, connect to internal Linux using `ssh USER@PRIVATE_IP`; verify login using the assigned key.
- From a Windows bastion use `Test-NetConnection INTERNAL_WINDOWS_IP -Port 3389`, then test RDP with authorized credentials.
- For a Linux bastion, an SSH tunnel can carry RDP. From your workstation run `ssh -N -L 127.0.0.1:13389:INTERNAL_WINDOWS_IP:3389 BASTION_USER@BASTION_PUBLIC_IP`, then connect the RDP client to `127.0.0.1:13389`. Use your real addresses and SSH key; keep the SSH session open. The explicit loopback bind avoids sharing the tunnel with other machines.
- Verify a non-bastion host cannot initiate the same internal management connection. Test Windows-to-Linux SSH or Linux-to-Windows RDP and expect failure unless later exercises explicitly authorize them.
- Confirm internal hosts have no public IPs. Test admin entry from an approved source; do not broaden rules to the whole internet to troubleshoot.

Host firewalls, SSH/RDP services and credentials must also be configured. Ping is not an appropriate standalone acceptance test because ICMP is not permitted by this baseline.

## State, updates and recovery

Initially, Terraform state is local to `networking/terraform.tfstate`. Protect and back it up to an access-controlled location outside Git. Plans can contain state/input values. Do not email state, commit it, or share it with other students. Do not assume an ignored file is encrypted.

Use one operator and one state for a deployment. For team collaboration, explicitly provision an appropriate remote backend before multiple people operate the lab: Azure Blob Storage for Azure, or S3 with supported state locking for AWS. Configure access controls, encryption and versioning. Backend storage is not created here. Migrate existing state with `terraform init -migrate-state` only after the destination backend is prepared and the state is backed up; do not use `-reconfigure` as a substitute for migration.

Before pulling updates, run `git status`. Preserve your work; do not use destructive reset commands. After pulling, run `terraform init`, `validate` and review a new plan. Use `init -upgrade` only for an intentional provider update, then review and commit the lock-file change.

If an apply partially fails, preserve state, read the error and check cloud resources. Fix the underlying permission/quota/configuration issue and rerun `plan`; do not rerun from a new empty clone. Lost state requires careful recovery/import, not blind recreation.

## Upgrade from the original NAT-based build

Use the original deployment state. Back it up securely, then run `terraform plan -out=remove-nat.tfplan` and `terraform show remove-nat.tfplan`. The plan should remove only the lab NAT/public IP resources and their associations (plus the internal NAT route on AWS). Review for unexpected replacements. Existing host internet sessions through NAT will stop working. Apply that saved plan only when ready for this connectivity change. Do not use `terraform state rm`: that would leave paid resources running. No live infrastructure was changed while preparing this update.

## Cleanup

If later compute exists, destroy its resources first using its own reviewed plan. Then, from this repository's `networking/` directory:

```text
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
```

Confirm the account, lab identifiers and every deletion. Then execute:

```text
terraform apply destroy.tfplan
terraform state list
```

The saved destroy plan executes without another confirmation. Expect **Destroy complete!** and an empty state resource listing. In the console, confirm the lab subnets and network are gone; if migrating from the original build, confirm its NAT/public IP resources were also removed. Billing dashboards can lag; verify resources directly. A dependency error usually means a later NIC/VM or manually added resource still uses the network.

Remove obsolete binary plan files after reviewing the result. Preserve protected state backups according to your course policy. Never delete state before destroying resources; that does not delete cloud infrastructure and can orphan paid resources.
