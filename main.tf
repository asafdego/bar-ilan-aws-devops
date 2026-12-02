module "networking" {
  source               = "./modules/networking"
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = ["10.0.10.0/24", "10.0.20.0/24"]
  private_subnet_cidrs = ["10.0.30.0/24", "10.0.40.0/24"]
  azs                  = ["us-east-1a", "us-east-1b"]
}

module "security" {
  source       = "./modules/security"
  vpc_id       = module.networking.vpc_id
  ssh_key_path = var.ssh_key_path
}

module "bastion" {
  source        = "./modules/bastion"
  subnet_id     = module.networking.public_subnet_ids[0]
  bastion_sg_id = module.security.bastion_sg_id
  key_name      = module.security.key_name
  s3_bucket_arn = module.storage.bucket_arn
}

module "alb_asg" {
  source             = "./modules/alb_asg"
  vpc_id             = module.networking.vpc_id
  public_subnet_ids  = module.networking.public_subnet_ids
  private_subnet_ids = module.networking.private_subnet_ids
  alb_sg_id          = module.security.alb_sg_id
  web_sg_id          = module.security.web_sg_id
  key_name           = module.security.key_name
}

module "storage" {
  source             = "./modules/storage"
  bucket_name        = var.bucket_name
  bastion_private_ip = module.bastion.bastion_private_ip
}
