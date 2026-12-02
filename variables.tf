variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "project_name" {
  type    = string
  default = "aws_biu_project"
}

variable "environment" {
  type    = string
  default = "development"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "bucket_name" {
  type    = string
  default = "my-s3-devops-content-asaf"
}

variable "ssh_key_path" {
  type    = string
  default = "/home/asafdego/Project/ssh_keys/bastion-key.pem"
}
