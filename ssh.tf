resource "tls_private_key" "generated" {
  count = var.create_ssh_key_pair ? 1 : 0

  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "local_sensitive_file" "generated_private_key" {
  count = var.create_ssh_key_pair ? 1 : 0

  filename        = local.ssh_private_key_path
  content         = tls_private_key.generated[0].private_key_pem
  file_permission = "0600"
}

resource "aws_key_pair" "generated" {
  count = var.create_ssh_key_pair ? 1 : 0

  key_name   = local.generated_ssh_key_pair_name
  public_key = tls_private_key.generated[0].public_key_openssh

  tags = {
    Name = local.generated_ssh_key_pair_name
  }
}
