mock_provider "aws" {
  mock_data "aws_ami" { defaults = { id = "ami-0123456789abcdef0" } }
}
override_data {
  target = data.terraform_remote_state.network
  values = { outputs = { "compute_context" = { "lab_name" = "test-lab", "tags" = { "Owner" = "test" }, "admin_access_configured" = true, "account_id" = "123456789012", "region" = "us-east-2" }, "subnet_ids" = { "external" = "subnet-0123456789abcde00", "internal-linux" = "subnet-0123456789abcde01", "internal-windows" = "subnet-0123456789abcde02" }, "security_group_ids" = { "bastion" = "sg-0123456789abcde00", "internal-linux" = "sg-0123456789abcde01", "internal-windows" = "sg-0123456789abcde02" } } }
}
variables {
  ssh_public_key = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQDNqwaR/OHo/9kYfW04syXIVh4RmLeLEmKIsHZx4Rr2gcxx8tLFjONNAb9yk4FtL2S9R9VLN3Z8nAqRtPr0qVveLavv2f83YP0aZtX+/etVqNm8iNxc2uPAByP79Gw9GsJZncxKTwEcGQb/1lEZJJlw+1QCHFxEeVxqYtP2KKXmAFzZSHhNON/5M8Pm5w9tFet1pjZxh7KzauN3ES2mPK5PPlvdazBrviSQfwXl9fTw2tz+Y4WkVwWHI6+90HwEZRUSzULZNSHq78n6tsruQxgRQWCJZWkdefzgzYKcHPXRbUUkw0vxYCQu8zlVkJakaClvVKIOob0WePgDRX2VIeW3 TEST-ONLY-public-fixture"
}
run "default_topology" {
  command = plan
  assert {
    condition     = aws_instance.vm["jump"].private_ip == "172.17.0.10"
    error_message = "AWS VMs must use the 172.17 address plan."
  }
  assert {
    condition     = length(aws_instance.vm) == 1 && aws_instance.vm["jump"].associate_public_ip_address && aws_instance.vm["jump"].ipv6_address_count == 1 && aws_instance.vm["jump"].instance_initiated_shutdown_behavior == "stop" && aws_instance.vm["jump"].credit_specification[0].cpu_credits == "standard"
    error_message = "Default VM count, address isolation, disk or credit policy is incorrect."
  }
}
