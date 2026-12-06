"""Local unit tests; never invoke real cloud or Terraform processes."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

SPEC = importlib.util.spec_from_file_location('lab', Path(__file__).resolve().parents[1] / 'scripts/lab.py')
lab = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lab)

class LifecycleTests(unittest.TestCase):
    def test_release_rejects_vm_deletion(self):
        with tempfile.TemporaryDirectory() as directory:
            stack = Path(directory)
            plan = {'resource_changes': [{'address':'azurerm_windows_virtual_machine.jump','change':{'actions':['delete']}}]}
            def fake_tf(stack, *args, **kwargs):
                return json.dumps(plan) if args[:2] == ('show', '-json') else None
            with patch.object(lab, 'tf', side_effect=fake_tf) as tf:
                with self.assertRaisesRegex(RuntimeError, 'unrelated'):
                    lab.public_mode(stack, False)
                self.assertFalse(any(call.args[1] == 'apply' for call in tf.call_args_list))

    def test_release_applies_only_ip_and_nic_changes(self):
        with tempfile.TemporaryDirectory() as directory:
            stack = Path(directory)
            plan = {'resource_changes': [
                {'address':'azurerm_network_interface.jump','change':{'actions':['update']}},
                {'address':'azurerm_public_ip.jump["IPv4"]','change':{'actions':['delete']}},
                {'address':'azurerm_public_ip.jump["IPv6"]','change':{'actions':['delete']}}]}
            def fake_tf(stack, *args, **kwargs):
                return json.dumps(plan) if args[:2] == ('show', '-json') else None
            with patch.object(lab, 'tf', side_effect=fake_tf) as tf, patch('builtins.input', return_value='APPLY'):
                lab.public_mode(stack, False)
                self.assertIn(unittest.mock.call(stack, 'apply', 'power.tfplan'), tf.call_args_list)
            self.assertEqual(json.loads((stack/'zz-power.auto.tfvars.json').read_text()), {'public_access_enabled':False})

    def test_declining_release_does_not_apply(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(lab, 'tf', return_value='{}') as tf, patch('builtins.input', return_value='no'):
                with self.assertRaisesRegex(RuntimeError, 'not applied'):
                    lab.public_mode(Path(directory), False)
                self.assertFalse(any(call.args[1] == 'apply' for call in tf.call_args_list))

    def test_stop_aws_uses_only_selected_host(self):
        outputs = {'lifecycle_context':{'value':{'account_id':'123456789012','region':'us-east-2'}},
                   'instance_ids':{'value':{'2019':'i-first','2022':'i-second'}}}
        def fake_run(args, capture=False):
            return '{"Account":"123456789012"}' if args[1]=='sts' else None
        with patch.object(lab, 'CLOUD', 'aws'), patch.object(lab, 'tf', return_value=json.dumps(outputs)), patch.object(lab, 'run', side_effect=fake_run) as run, patch('sys.argv', ['lab.py','stop','windows-servers','--host','2019']):
            lab.main()
            stop = next(call.args[0] for call in run.call_args_list if 'stop-instances' in call.args[0])
            self.assertIn('i-first', stop)
            self.assertNotIn('i-second', stop)

    def test_wrong_aws_account_refused(self):
        outputs = {'lifecycle_context':{'value':{'account_id':'123456789012','region':'us-east-2'}}, 'instance_ids':{'value':{'jump':'i-test'}}}
        with patch.object(lab, 'CLOUD', 'aws'), patch.object(lab, 'tf', return_value=json.dumps(outputs)), patch.object(lab, 'run', return_value='{"Account":"999999999999"}') as run, patch('sys.argv',['lab.py','stop','jump-host']):
            with self.assertRaisesRegex(RuntimeError, 'account'):
                lab.main()
            self.assertEqual(run.call_count,1)

if __name__ == '__main__':
    unittest.main()
