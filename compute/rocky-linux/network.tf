variable "network_state_path" {
  description = "Optional absolute path to this lab's networking state. Default is the sibling local root."
  type        = string
  default     = null
}
data "terraform_remote_state" "network" {
  backend = "local"
  config  = { path = var.network_state_path != null ? var.network_state_path : "${path.module}/../../networking/terraform.tfstate" }
}
locals {
  network = data.terraform_remote_state.network.outputs
  context = local.network.compute_context
}

output "lifecycle_context" { value = local.context }
