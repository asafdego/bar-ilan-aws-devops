output "bastion_private_ip" {
  value = aws_instance.bastion_host.private_ip
}

output "bastion_public_ip" {
  value = aws_instance.bastion_host.public_ip
}
