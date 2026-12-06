# Remote access: Windows jump host, WireGuard and Tailscale

[Documentation index](README.md) · [Compute lifecycle](compute.md) · [Architecture](architecture.md)

This is the central guide for access methods, credentials, firewall rules, connection tests and the optional Azure–AWS link. The default build still has seven VMs and a Windows jump host. **The optional external Rocky Linux bastion is documented but not provisioned by these Terraform roots.** Enabling firewall or routing options does not create, install or configure that host. Keep its separately managed VM/NIC/disk state independent from networking.

## Addresses and default Windows access

- Jump host private IPv4: `172.17.0.10`.
- Windows Server addresses: `172.17.20.19`, `.22`, `.25` for 2019/2022/2025.
- Rocky addresses: `172.17.10.11`, `.12`, `.13`.
- Jump host to Linux: TCP 22. Jump host to Windows: TCP 3389. Use **private IPv4** for these connections.
- Inbound jump-host RDP is restricted to networking's `admin_cidrs` (IPv4) and `admin_ipv6_cidrs` (IPv6). At least one trusted range is required for a public jump host. Neither `0.0.0.0/0` nor `::/0` is accepted. SSH server access into the jump host is not opened; it uses an SSH client.
- Only external is dual-stack. Internal hosts have no attached public IPs and no IPv6 assignment. They have no general internet egress because no NAT is provisioned. Package updates and software downloads need an explicit later design; cloud-init does not download packages.
- AWS assigns a global /56 to the VPC and a /64 to external, with an IPv6 default route to the internet gateway. The jump instance requests one IPv6 address.
- The jump host's IPv4/IPv6 must not be treated as stable addresses across a release/recreate. Connecting over IPv6 also requires an IPv6-capable administrator connection and a matching trusted IPv6 prefix.

The jump-host compute stack provides public IPv4 and IPv6. No NAT Gateway is provisioned. A Windows desktop license is distinct from VM capacity: the user selected Windows Server 2022 for the jump host to avoid Windows 11 BYOL/Dedicated Host cost. Windows Server licensing is included in the instance rate; this configuration does not deploy Windows 11 on AWS.

## SSH keys

If `Get-Command ssh, ssh-keygen` fails on the jump, install OpenSSH Client from an elevated PowerShell window with `Add-WindowsCapability -Online -Name OpenSSH.Client~~~~0.0.1.0` and verify it before continuing. This download requires the jump host's internet path.

To SSH *from the jump host*, generate the Rocky SSH key **on the jump host** and supply only its `.pub` contents to the Rocky stack before building it. For example, in jump-host PowerShell:

```powershell
New-Item -ItemType Directory -Force "$HOME\.ssh" | Out-Null
ssh-keygen -t rsa -b 4096 -f "$HOME\.ssh\lab-rocky"
Get-Content "$HOME\.ssh\lab-rocky.pub"
```

Choose a passphrase and enter it when SSH prompts. Do not overwrite an existing key. Keep the filename `lab-rocky` to match the connection commands below.

Copy only that public text to the Terraform workstation. Do not paste private keys into Terraform, user data, source control or RDP clipboard. The jump host's private key stays there. Independent creation of Rocky remains supported if you supply a suitable public key in advance. Changing an AWS key-pair definition does not reliably rotate an existing guest's authorized keys; rotate inside the guest or intentionally rebuild.

For VPN access through Linux, generate an SSH key on your own workstation and install its public half in the Linux bastion user's `~/.ssh/authorized_keys`. Install the appropriate public key on internal Rocky hosts too (or supply it at initial Terraform creation). SSH ProxyJump authenticates to both hosts using your local keys; no private key or agent forwarding is needed on the bastion. Keep Windows password-recovery keys separate. Validate SSH host-key fingerprints using the cloud console before accepting them.

## Connect through the Windows jump host

From the **workstation repository root**, get the current outputs:

```text
terraform -chdir=compute/jump-host output
terraform -chdir=compute/windows-servers output
```

The second command is for after that group is built. A stopped/restarted host may have a new public address; use `python scripts/lab.py status jump-host` (`python3` on Linux) for live status. For first build, log into the jump before creating internal hosts.

For Windows, open **Remote Desktop Connection** (`mstsc`), choose **Show Options**, enter the jump's public IPv4 as Computer, and select **Use a different account** if Windows offers the wrong saved identity. Use the VM-local username below (prefix with `.\` if a domain is being assumed). For Linux, open Remmina, create a connection with protocol **RDP**, and enter the same server, username and password. Verify the destination and any unfamiliar certificate with your instructor before accepting a warning. Keep Windows credentials out of command arguments and screenshots.

Use the jump's current public IPv4 for RDP (`mstsc /v:ADDRESS` on Windows), or bracket the IPv6 literal (`mstsc /v:[IPv6_ADDRESS]`). Your public source must match the trusted networking input; default empty CIDR lists intentionally block public jump deployment.

AWS generates each Windows VM's Administrator password. Retrieve it using that stack's instance ID and the corresponding RSA private key, kept on your workstation:

```text
aws ec2 get-password-data --region us-east-2 --instance-id REPLACE_INSTANCE_ID --priv-launch-key PATH_TO_PRIVATE_KEY
```

Use username `Administrator`. `PasswordData` in the decrypted response is the password for that instance; repeat retrieval for every Windows server. Supply the actual PEM path, for example `"$HOME/.ssh/lab-windows.pem"`. Wait up to 15 minutes for first-boot EC2Launch initialization if PasswordData is empty. Run this in a private terminal; the decrypted password is sensitive and must not be logged or committed. The jump's startup script enables RDP and installs OpenSSH Client through Windows servicing; its public connection supports the download. Internal Windows scripts do not fetch packages. Diagnose startup logs if client installation fails; RDP configuration runs first.

From the jump host:

```powershell
Test-NetConnection 172.17.10.11 -Port 22
Test-NetConnection 172.17.20.19 -Port 3389
ssh -i "$HOME\.ssh\lab-rocky" rocky@172.17.10.11
mstsc /v:172.17.20.19
```

Repeat for all six internal addresses. Use the SSH key generated on the jump; the AWS Rocky default account is `rocky`, Azure uses `labadmin`. Confirm each OS version (`Get-ComputerInfo` or `cat /etc/rocky-release`). Test that a non-jump host cannot initiate internal SSH/RDP. Do not expect general internet access from the internal AWS hosts: no NAT was added. Windows activation/updates may require additional connectivity; test activation and document any missing dependency before class.

On a Linux workstation use an RDP client such as [Remmina](https://remmina.org/how-to-install-remmina/); enter the same host address and Windows credentials. Keep passwords out of command-line arguments. Use the current cloud address after a restart; [compute lifecycle](compute.md) explains stopping, IP release and rebuilding.

## Optional Linux bastion prerequisites

Provision a separate Rocky Linux 9 x86-64 VM in `external` at **172.17.0.11**, leaving the Windows jump at `172.17.0.10`. Use the repository's Linux AMD size and 32-GiB disk default. This adds one VM, one disk and, for the public WireGuard endpoint described here, a billable public IPv4. It is not included in the seven-host price estimate. AWS then needs **16 Standard On-Demand vCPUs** instead of 14 in Ohio.

Use an SSH-key-only administrator (`labadmin` on Azure, `rocky` on AWS). Bootstrap through the existing Windows jump host using `ssh USER@172.17.0.11`, after enabling the rules below. The VM must have working outbound DNS/HTTPS for packages and Tailscale. Neither cloud's external subnet supplies IPv4 internet access to this host without a public IPv4 or another explicitly configured egress path. Do not put the VPN software on an internal target and assume it has the external host's connectivity.

Azure: attach the NIC to the external subnet; its subnet NSG supplies filtering. AWS: attach only the dedicated `linux_bastion_security_group_id` output, not the Windows bastion or target groups. Set public IPv4 assignment explicitly; subnet-wide assignment is off. Never reuse `.10` for this extra host.

## Enable the optional firewall rules

In `networking/terraform.tfvars` (replace the example address with your current public IPv4):

```hcl
enable_linux_bastion_access = true
wireguard_client_cidrs      = ["203.0.113.10/32"]
```

```text
terraform -chdir=networking init
terraform -chdir=networking plan -out=access.tfplan
terraform -chdir=networking show access.tfplan
terraform -chdir=networking apply access.tfplan
```

Review before applying. For Tailscale-only access use an empty `wireguard_client_cidrs` list. With the feature disabled, none of the extra access rules are created.

| Path | Protocol/port | Cloud control |
|---|---|---|
| Trusted public IPv4 clients → Linux bastion | UDP 51820 | Azure external NSG targeting `.11`; AWS dedicated Linux bastion SG |
| Windows jump → Linux bastion bootstrap | TCP 22 | Only the existing Windows jump IP/SG |
| Linux bastion → internal Linux | TCP 22 | Additional internal NSG/SG rule |
| Linux bastion → internal Windows | TCP 3389 | Additional internal NSG/SG rule |
| Tailscale control/relay connections | Outbound TCP 443 | Existing egress permits this |
| Tailscale traversal / direct peers | Outbound UDP (including STUN 3478) | Existing egress permits this |

WireGuard uses **UDP 51820 by convention**, explicitly set below; it is configurable, not an obligatory protocol port. Tailscale normally needs no inbound cloud rule and can relay over HTTPS. Its usual direct listener is UDP 41641, **not 51820**. No inbound 41641 rule is added here. Only add a narrowly scoped rule and matching host firewall exception if direct connectivity is needed after testing. The examples use IPv4 public endpoints; IPv6 VPN ingress is not configured.

## WireGuard: reach the Linux bastion

On the optional Rocky bastion (keep the bootstrap session open):

```bash
sudo dnf install -y epel-release
sudo dnf install -y wireguard-tools firewalld
sudo systemctl enable --now firewalld
sudo install -d -m 700 /etc/wireguard
sudo sh -c 'umask 077; wg genkey > /etc/wireguard/server.key; wg pubkey < /etc/wireguard/server.key > /etc/wireguard/server.pub'
sudo cat /etc/wireguard/server.pub
```

Run key generation only once on a new host: rerunning replaces the key and breaks existing peers. Exchange **public** keys only. Use `sudoedit /etc/wireguard/wg0.conf` to create this file, substituting keys locally; never commit the config or display the private key in a shared terminal:

```ini
[Interface]
Address = 10.99.17.1/24
ListenPort = 51820
PrivateKey = SERVER_PRIVATE_KEY

[Peer]
PublicKey = CLIENT_PUBLIC_KEY
AllowedIPs = 10.99.17.2/32
```

The server private key is the content of `/etc/wireguard/server.key`; insert it using a local privileged editor. Give every client its own key and unique tunnel `/32`. Check that `10.99.17.0/24` does not overlap a workstation/VPN route.

On the bastion inspect `sudo firewall-cmd --get-active-zones` and `ip -br address`. Substitute the actual uplink zone for `public` below if different. The cloud rule already restricts UDP sources; the host firewall must also permit the listener and tunnel SSH:

```bash
sudo firewall-cmd --permanent --zone=public --add-port=51820/udp
sudo firewall-cmd --permanent --new-zone=labvpn
sudo firewall-cmd --permanent --zone=labvpn --add-interface=wg0
sudo firewall-cmd --permanent --zone=labvpn --add-service=ssh
sudo firewall-cmd --reload
sudo chmod 600 /etc/wireguard/wg0.conf
sudo systemctl enable --now wg-quick@wg0
sudo wg show wg0
```

Create the zone only if it does not already exist. Keep SELinux and host firewalls enabled. Check `sudo systemctl status sshd`; keep SSH available for the private bootstrap path. Cloud ingress still blocks public TCP 22. This host-access mode does **not** need IP forwarding, masquerading, a default VPN route or cloud route changes.

Windows client: install the [official WireGuard client](https://www.wireguard.com/install/), choose **Add empty tunnel**, retain its generated private key locally, and copy its public key to the server peer. Fill in:

```ini
[Interface]
PrivateKey = CLIENT_PRIVATE_KEY
Address = 10.99.17.2/32

[Peer]
PublicKey = SERVER_PUBLIC_KEY
Endpoint = LINUX_BASTION_PUBLIC_IPV4:51820
AllowedIPs = 10.99.17.1/32
PersistentKeepalive = 25
```

Activate the tunnel. On Ubuntu, install `wireguard`, generate the client key with `wg genkey` under `umask 077`, derive its public key with `wg pubkey`, store this configuration as `/etc/wireguard/lab.conf` with mode 600, then run `sudo wg-quick up lab`. Stop with `sudo wg-quick down lab`. Never copy the server's private key to a client.

Generate traffic with `ssh USER@10.99.17.1`. On the server, `sudo wg show wg0` should report a recent handshake and traffic counters. A handshake alone does not prove SSH authentication or internal access. If the public endpoint changes after stop/start, update client endpoints; a NATed client may need keepalive. Add its new public `/32` to the Terraform allowlist when its source changes.

## Tailscale: reach the Linux bastion

Use a school-approved tailnet and verify its [plan and education eligibility](https://tailscale.com/pricing); do not assume a personal free plan covers a class. Install from the [official Linux instructions](https://tailscale.com/download/linux). On Rocky, ensure `curl` is installed (`sudo dnf install -y curl`). One auditable installation path is to download and review the vendor installer before running it:

```bash
curl -fsSL https://tailscale.com/install.sh -o /tmp/tailscale-install.sh
less /tmp/tailscale-install.sh
sudo sh /tmp/tailscale-install.sh
sudo systemctl enable --now tailscaled
sudo tailscale up
sudo tailscale ip -4
sudo tailscale status
```

Complete the printed browser login using the intended tailnet. Install [Tailscale for Windows](https://tailscale.com/download/windows) or Linux on your workstation and sign into that same tailnet. Do not put auth keys in Terraform, shell history or Git. This guide uses ordinary OpenSSH over Tailscale, not the separate Tailscale SSH service; no `--ssh`, exit node or subnet-router advertisement is required.

Have the tailnet administrator restrict the bastion to authorized students and TCP 22. For example, merge this into the lab tailnet policy after replacing the identity and the bastion's actual Tailscale IPv4:

```json
{
  "grants": [
    {"src": ["student@example.edu"], "dst": ["100.100.100.100"], "ip": ["tcp:22"]}
  ]
}
```

Grants are additive: remove conflicting broad allow-all rules in the **lab** policy; adding a narrow grant does not override them. Preserve unrelated policies in a shared tailnet. Test both an authorized and an unauthorized identity. The address above is only a placeholder. Review node approval, expiry and revocation with the instructor.

Use `tailscale ping BASTION_TAILSCALE_IP` and `tailscale netcheck` to distinguish direct and relay paths, then `ssh USER@BASTION_TAILSCALE_IP` to verify actual access. Tailscale normally manages its own Linux firewall rules; do not disable netfilter management or expose public SSH as a troubleshooting shortcut.

## Internal SSH and RDP through either VPN

Use `10.99.17.1` for WireGuard or the bastion's Tailscale IP below. Configure these aliases in your workstation's `~/.ssh/config` (Windows: `%USERPROFILE%\.ssh\config`), replacing USER, VPN_ADDRESS and key paths:

```sshconfig
Host lab-vpn
    HostName VPN_ADDRESS
    User USER
    IdentityFile ~/.ssh/lab-bastion
    IdentitiesOnly yes

Host lab-rocky01
    HostName 172.17.10.11
    User rocky
    IdentityFile ~/.ssh/lab-rocky
    IdentitiesOnly yes
    ProxyJump lab-vpn
```

```text
ssh lab-rocky01
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:13389:172.17.20.19:3389 lab-vpn
```

Keep the second command running, then use Windows `mstsc /v:127.0.0.1:13389` or Remmina's RDP connection to `127.0.0.1:13389`. Authenticate with the **target Windows Server** credentials. The local port is bound only to loopback. Close the SSH session to close the tunnel. Change the target address for Server 2022/2025; use different local ports for simultaneous sessions. If forwarding is rejected, inspect the bastion's effective `sshd -T` settings (`AllowTcpForwarding`, `PermitOpen`) and authorized-key restrictions.

## Optional WireGuard site-to-site: Azure ↔ AWS

Azure is **172.16.0.0/16**; AWS is **172.17.0.0/16**. This add-on connects these private ranges through the optional Linux hosts at Azure `172.16.0.11` and AWS `172.17.0.11`. It uses the existing `wg0` UDP 51820 listener and an additional site peer. Tailscale is an alternative for workstation access, not the transport for this cross-cloud link.

1. Provision and bootstrap both optional Linux bastions; confirm each has a reachable public IPv4. No managed VPN/NAT gateway is required. Additional VM, disk, public IPv4 and cross-cloud internet-transfer charges apply.
2. Add the opposite bastion's public IPv4 `/32` to **each** `wireguard_client_cidrs` list, retaining authorized workstation entries. Apply the reviewed networking plan with site-to-site still disabled.
3. Append the peer below to each `/etc/wireguard/wg0.conf`, with the opposite server's public key and public endpoint. Keep the original interface and any workstation peers. Do not add overlapping `AllowedIPs` to multiple peers on the same host.

Azure peer:

```ini
[Peer]
PublicKey = AWS_SERVER_PUBLIC_KEY
Endpoint = AWS_BASTION_PUBLIC_IPV4:51820
AllowedIPs = 172.17.0.0/16
PersistentKeepalive = 25
```

AWS peer:

```ini
[Peer]
PublicKey = AZURE_SERVER_PUBLIC_KEY
Endpoint = AZURE_BASTION_PUBLIC_IPV4:51820
AllowedIPs = 172.16.0.0/16
PersistentKeepalive = 25
```

4. Enable IPv4 forwarding **in both Linux guests**:

```bash
printf 'net.ipv4.ip_forward=1\n' | sudo tee /etc/sysctl.d/90-lab-wireguard.conf
sudo sysctl --system
```

5. Enable Azure NIC forwarding on the **Linux** bastion NIC (also record it in that host's own provisioning configuration):

```text
az network nic update --resource-group LINUX_BASTION_RESOURCE_GROUP --name LINUX_BASTION_NIC --ip-forwarding true
```

Disable AWS source/destination checks on the **Linux** bastion ENI and record `source_dest_check = false` in its provisioning configuration:

```text
aws ec2 modify-network-interface-attribute --region us-east-2 --network-interface-id LINUX_BASTION_ENI --no-source-dest-check
```

6. Configure the host's forwarding policy. This example uses Rocky firewalld, `labvpn` for `wg0` and `public` for the uplink. Substitute the actual uplink zone. No SNAT/masquerade is used: target firewalls must see original jump-host private addresses. For this repository's host use these Bash variables:

```bash
LOCAL_NET=172.17
REMOTE_NET=172.16
sudo firewall-cmd --permanent --new-policy=lab-to-site
sudo firewall-cmd --permanent --policy=lab-to-site --add-ingress-zone=public
sudo firewall-cmd --permanent --policy=lab-to-site --add-egress-zone=labvpn
sudo firewall-cmd --permanent --policy=lab-to-site --set-target=DROP
sudo firewall-cmd --permanent --new-policy=site-to-lab
sudo firewall-cmd --permanent --policy=site-to-lab --add-ingress-zone=labvpn
sudo firewall-cmd --permanent --policy=site-to-lab --add-egress-zone=public
sudo firewall-cmd --permanent --policy=site-to-lab --set-target=DROP
for host in 10 11; do
  sudo firewall-cmd --permanent --policy=lab-to-site --add-rich-rule="rule family=ipv4 source address=$LOCAL_NET.0.$host/32 destination address=$REMOTE_NET.10.0/24 port port=22 protocol=tcp accept"
  sudo firewall-cmd --permanent --policy=lab-to-site --add-rich-rule="rule family=ipv4 source address=$LOCAL_NET.0.$host/32 destination address=$REMOTE_NET.20.0/24 port port=3389 protocol=tcp accept"
  sudo firewall-cmd --permanent --policy=site-to-lab --add-rich-rule="rule family=ipv4 source address=$REMOTE_NET.0.$host/32 destination address=$LOCAL_NET.10.0/24 port port=22 protocol=tcp accept"
  sudo firewall-cmd --permanent --policy=site-to-lab --add-rich-rule="rule family=ipv4 source address=$REMOTE_NET.0.$host/32 destination address=$LOCAL_NET.20.0/24 port port=3389 protocol=tcp accept"
done
sudo firewall-cmd --reload
sudo systemctl restart wg-quick@wg0
ip route show dev wg0
sudo wg show wg0
```

Create policies once; inspect existing policies before changing them. Restarting wg0 disconnects active WireGuard sessions; perform it through the Windows bootstrap path. Stateful reply traffic is allowed. The resulting routing reaches the opposite `/16`, but cloud and host rules permit **only jump-host-originated SSH to Linux and RDP to Windows**. This is not unrestricted lateral access, DNS/AD connectivity or an internet exit gateway. VPN clients still use the SSH proxy/tunnel method above.

7. After both routers are configured, enable the Terraform routes in each repo's `networking/terraform.tfvars`:

```hcl
enable_linux_bastion_access = true
enable_site_to_site         = true
# Keep wireguard_client_cidrs set to the actual opposite public IPv4 /32.
```

AWS additionally requires:

```hcl
wireguard_network_interface_id = "eni-REPLACE_WITH_ACTUAL_LINUX_BASTION_ENI"
```

Run `init`, `plan -out=site.tfplan`, `show site.tfplan`, then `apply site.tfplan` with `-chdir=networking` in **each repository**. Azure attaches a route table to all three subnets with `172.17.0.0/16 → VirtualAppliance 172.16.0.11`. AWS adds `172.16.0.0/16 → Linux bastion ENI` to external and internal route tables. Internal ingress rules admit remote `.0.10` and `.0.11` sources on TCP 22/3389 only. Terraform cannot verify that a supplied ENI actually belongs to the intended working router; inspect its VPC/subnet/private address before applying. No cross-repository state dependency is introduced.

The Windows jump stays separate from the Linux WireGuard router. From Azure's Windows jump test AWS `172.17.10.11:22` and `172.17.20.19:3389`; from AWS's Windows jump test Azure `172.16.10.11:22` and `172.16.20.19:3389`. Use `Test-NetConnection`, then actual SSH/RDP logins with the **destination cloud's** credentials. Negative-test an internal VM as initiator: it should remain blocked. Both routes and both peer configurations must exist for replies. Inspect packet counters and `tcpdump -ni wg0` when diagnosing; avoid logging sensitive payloads.

### Disable or rebuild the add-on

Set `enable_site_to_site = false` and apply in both networking roots **before** deleting or stopping the routers. Remove the site peer blocks, restart wg0 through a surviving bootstrap path, and remove the two dedicated firewalld policies if no longer used. Disable OS/NIC forwarding only when no other approved function needs it. For complete VPN removal, disable the optional bastion rules and clear client CIDRs in Terraform, revoke Tailscale node access or WireGuard peer keys, then destroy the separately managed Linux hosts and their billable IPs/disks. Existing `scripts/lab.py` commands do not manage these optional hosts.

If a router stops, the remote routes blackhole traffic until it returns or the routes are disabled. After AWS public IPv4 changes, update the Azure peer endpoint and allowlist; do the reverse after an Azure IP replacement. Update the AWS ENI input after replacing that Linux NIC. Cloud route and SG/NSG objects have no standing charge, but the routers and network usage are billable.

## Verification and troubleshooting

- Check public endpoint, trusted source `/32`, cloud UDP rule and OS listener with `sudo ss -lunp`; a TCP port test cannot validate WireGuard UDP.
- Verify VPN handshake, SSH login, target TCP reachability and target login separately. Check host firewalls as well as cloud rules.
- For WireGuard site routing, inspect `ip route`, `sysctl net.ipv4.ip_forward`, Azure NIC forwarding/AWS source checks, firewalld policies and return routes. Do not add masquerading to hide a missing route.
- Test direct Tailscale and relay connectivity; an approved node and a successful `tailscale ping` do not prove that tailnet policy allows SSH.
- Confirm unapproved public sources, unapproved tailnet identities and ordinary internal VMs cannot initiate management access.
- Verify after reboot. None of these installation commands or cloud connectivity tests have been executed as part of repository authoring.

## Sources

Checked December 6, 2026: [WireGuard quick start](https://www.wireguard.com/quickstart/), [Rocky WireGuard guide](https://docs.rockylinux.org/guides/security/wireguard_vpn/), [Tailscale firewall ports](https://tailscale.com/docs/reference/faq/firewall-ports), [Tailscale grants](https://tailscale.com/docs/reference/syntax/grants), [Azure user-defined routing](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-networks-udr-overview), and [AWS appliance routing](https://docs.aws.amazon.com/vpc/latest/userguide/route-table-options.html).
