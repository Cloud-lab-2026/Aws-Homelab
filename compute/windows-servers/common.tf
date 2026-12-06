variable "ssh_public_key" {
  description = "RSA public key: authenticates Rocky SSH or encrypts Windows Administrator password. Private key stays on workstation."
  type        = string
  validation {
    condition     = startswith(var.ssh_public_key, "ssh-rsa ")
    error_message = "Supply an RSA OpenSSH public key; AWS Windows password decryption needs RSA."
  }
}
variable "instance_type" {
  type    = string
  default = "t3a.large"
}
resource "aws_key_pair" "lab" {
  key_name_prefix = "${local.context.lab_name}-windows-servers-"
  public_key      = var.ssh_public_key
}
