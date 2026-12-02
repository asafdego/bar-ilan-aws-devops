output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.alb_asg.alb_dns_name
}

output "bastion_public_ip" {
  description = "Public IP of the Bastion Host"
  value       = module.bastion.bastion_public_ip
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket"
  value       = module.storage.bucket_name
}
