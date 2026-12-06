#!/usr/bin/env python3
"""Operate only VMs named in the selected Terraform stack's outputs."""
import argparse
import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
CLOUD = 'azure' if (ROOT / 'networking/providers.tf').read_text().find('azurerm') >= 0 else 'aws'

def run(args, capture=False):
    result = subprocess.run(args, check=True, text=True, stdout=subprocess.PIPE if capture else None)
    return result.stdout if capture else None

def tf(stack, *args, capture=False):
    return run(['terraform', f'-chdir={stack}', *args], capture)

def public_mode(stack, enabled):
    # Persistent, ignored input prevents a normal apply from silently restoring released IPs.
    (stack / 'zz-power.auto.tfvars.json').write_text(json.dumps({'public_access_enabled': enabled}) + '\n')
    tf(stack, 'plan', '-input=false', '-out=power.tfplan')
    plan = json.loads(tf(stack, 'show', '-json', 'power.tfplan', capture=True))
    allowed = {'azurerm_network_interface.jump', 'azurerm_public_ip.jump["IPv4"]', 'azurerm_public_ip.jump["IPv6"]'}
    for change in plan.get('resource_changes', []):
        actions = change['change']['actions']
        if actions == ['no-op'] or actions == ['read']:
            continue
        if change['address'] not in allowed:
            raise RuntimeError('Public-IP operation refuses unrelated changes: ' + change['address'])
        if change['address'] == 'azurerm_network_interface.jump' and actions != ['update']:
            raise RuntimeError('Refusing NIC replacement during an IP-only operation.')
        if change['address'].startswith('azurerm_public_ip.') and actions != (['create'] if enabled else ['delete']):
            raise RuntimeError('Unexpected public IP operation: ' + str(actions))
    tf(stack, 'show', 'power.tfplan')
    if input('Type APPLY to execute this IP/NIC-only plan: ').strip() != 'APPLY':
        raise RuntimeError('Plan not applied. Desired public-access setting remains in zz-power.auto.tfvars.json; IP charges may continue.')
    tf(stack, 'apply', 'power.tfplan')
    (stack / 'power.tfplan').unlink(missing_ok=True)

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action', choices=['stop', 'start', 'status', 'stop-release'])
    parser.add_argument('stack', choices=['windows-servers', 'rocky-linux', 'jump-host'])
    parser.add_argument('--host', help='Optional map key: 2019, 2022, 2025, rocky01/02/03, or jump')
    args = parser.parse_args()
    stack = ROOT / 'compute' / args.stack
    outputs = json.loads(tf(stack, 'output', '-json', capture=True))
    context = outputs['lifecycle_context']['value']
    ids = outputs['vm_ids' if CLOUD == 'azure' else 'instance_ids']['value']
    if args.host:
        if args.host not in ids:
            raise RuntimeError('Host not present in this state: ' + args.host)
        ids = {args.host: ids[args.host]}
    if not ids:
        raise RuntimeError('No VMs in selected stack; build it first.')
    if args.action == 'stop-release' and not (CLOUD == 'azure' and args.stack == 'jump-host'):
        raise RuntimeError('stop-release is for the Azure jump host. AWS stop automatically releases its assigned public IPv4.')
    if CLOUD == 'aws':
        account = json.loads(run(['aws', 'sts', 'get-caller-identity', '--output', 'json'], True))['Account']
        if account != context['account_id']:
            raise RuntimeError('AWS credential account does not match this Terraform stack.')
        common = ['--region', context['region'], '--instance-ids', *ids.values()]
        if args.action == 'status':
            run(['aws', 'ec2', 'describe-instances', *common, '--query', 'Reservations[].Instances[].{Id:InstanceId,State:State.Name,PublicIPv4:PublicIpAddress,IPv6:NetworkInterfaces[].Ipv6Addresses[].Ipv6Address}', '--output', 'json'])
        else:
            run(['aws', 'ec2', args.action + '-instances', *common])
            run(['aws', 'ec2', 'wait', 'instance-stopped' if args.action == 'stop' else 'instance-running', *common])
    else:
        subscription = context['subscription_id']
        if args.action == 'start' and args.stack == 'jump-host':
            public_mode(stack, True)
        for name, vm_id in ids.items():
            print(name, flush=True)
            common = ['--ids', vm_id, '--subscription', subscription]
            if args.action == 'status':
                run(['az', 'vm', 'show', '-d', *common, '--query', '{Name:name,State:powerState,PublicIPs:publicIps}', '--output', 'json'])
            else:
                run(['az', 'vm', 'start' if args.action == 'start' else 'deallocate', *common])
        if args.action == 'stop-release':
            public_mode(stack, False)
            # Ensure the VM remains deallocated after the NIC change.
            for vm_id in ids.values():
                run(['az', 'vm', 'deallocate', '--ids', vm_id, '--subscription', subscription])
    print('Operation completed. Retained OS disks still incur storage charges.')

if __name__ == '__main__':
    try:
        main()
    except (subprocess.CalledProcessError, RuntimeError, KeyError) as error:
        print('ERROR:', error, file=sys.stderr)
        sys.exit(1)
