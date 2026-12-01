terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}



# Configure the AWS Provider
provider "aws" {
  region = "us-east-1"
   default_tags {
    tags = {
      Project     = "aws_biu_project"
      Environment = "development"
      ManagedBy   = "terraform"
    }
  }
}

 
# Create a VPC
resource "aws_vpc" "main" {
  cidr_block = "10.0.0.0/16"
  tags = {
    Name = "vpc-main"
  }
}

# Create Public Subnet 1
resource "aws_subnet" "public_subnet_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.10.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "us-east-1a"

  tags = {
    Name = "public-subnet-1"
  }
}

# Create Private Subnet 1
resource "aws_subnet" "private_subnet_1" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.30.0/24"
  availability_zone       = "us-east-1a"

  tags = {
    Name = "private-subnet-1"
  }
}

# Create Public Subnet 2
resource "aws_subnet" "public_subnet_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.20.0/24"
  map_public_ip_on_launch = true
  availability_zone       = "us-east-1b"

  tags = {
    Name = "public-subnet-2"
  }
}


# Create Private Subnet 2
resource "aws_subnet" "private_subnet_2" {
  vpc_id                  = aws_vpc.main.id
  cidr_block              = "10.0.40.0/24"
  availability_zone       = "us-east-1b"

  tags = {
    Name = "private-subnet-2"
  }
}

# Create Internet GateWay
resource "aws_internet_gateway" "gw" {
  vpc_id = aws_vpc.main.id

  tags = {
    Name = "main-igw"
  }
}




# Create elastic IP for NAT gw
resource "aws_eip" "nat_eip" {
  domain     = "vpc"
  depends_on = [aws_internet_gateway.gw]
  tags = {
    Name = "nat-ip"
  }
}

# Create NAT gw
resource "aws_nat_gateway" "nat" {
  allocation_id = aws_eip.nat_eip.id
  subnet_id     = aws_subnet.public_subnet_1.id

  tags = {
    Name = "main-nat"
  }

  depends_on = [aws_internet_gateway.gw]
}


#  Create Public route table to internet gw
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.gw.id
  }

  tags = {
    Name = "public-route-table"
  }
}

# Create Private route table to NAT
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.nat.id
  }

  tags = {
    Name = "private-route-table"
  }
}



# Attach public subnets
resource "aws_route_table_association" "public_1" {
  subnet_id      = aws_subnet.public_subnet_1.id
  route_table_id = aws_route_table.public_rt.id
}

resource "aws_route_table_association" "public_2" {
  subnet_id      = aws_subnet.public_subnet_2.id
  route_table_id = aws_route_table.public_rt.id
}

# attach private subnets
resource "aws_route_table_association" "private_1" {
  subnet_id      = aws_subnet.private_subnet_1.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_2" {
  subnet_id      = aws_subnet.private_subnet_2.id
  route_table_id = aws_route_table.private_rt.id
}


# Create Bastion server
resource "aws_instance" "bastion_host" {
  ami           = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
  instance_type = "t3.micro"
  subnet_id     = aws_subnet.public_subnet_1.id
  vpc_security_group_ids      = [aws_security_group.bastion_sg.id]
  key_name = aws_key_pair.generated_key.key_name
  iam_instance_profile = aws_iam_instance_profile.bastion_profile.name


  tags = {
    Name = "Bastion-Host"
  }
}

# Create SG group for Bastion
resource "aws_security_group" "bastion_sg" {
  name        = "Bastion-SG"
  description = "Allow SSH access to Bastion host"
  vpc_id      = aws_vpc.main.id

  # Inbound rule SSH
  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]


  }

  # Outbound rule to internet
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]


  }

  tags = {
    Name = "Bastion-SG"
  }
}

# Create Key Pair
resource "tls_private_key" "bastion_key_pair" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

# Upload the Key Pair to AWS
resource "aws_key_pair" "generated_key" {
  key_name   = "bastion-key"
  public_key = tls_private_key.bastion_key_pair.public_key_openssh
}

# Saving the Key
resource "local_file" "ssh_key" {
  filename = "/home/asafdego/Project/ssh_keys/bastion-key.pem"
  content         = tls_private_key.bastion_key_pair.private_key_pem
  file_permission = "0400"
}




# Create SG group for web server
resource "aws_security_group" "web_sg" {
  name        = "Web-SG"
  description = "Security Group for Web Server"
  vpc_id      = aws_vpc.main.id

  ingress {
  description = "Allow SSH traffic"
  from_port   = 22
  to_port     = 22
  protocol    = "tcp"
  security_groups = [aws_security_group.bastion_sg.id]

}

ingress {
  description = "Allow HTTP traffic"
  from_port   = 80
  to_port     = 80
  protocol    = "tcp"
  security_groups = [aws_security_group.alb_sg.id]
}


  # Outbound rule to internet
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]


  }

  tags = {
    Name = "Web-SG"
  }
}


# Create Template
 resource "aws_launch_template" "web_template" {
  name_prefix   = "Web-Template"
  image_id      = "resolve:ssm:/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64" # Amazon Linux 2023
  instance_type = "t3.micro"

   metadata_options {
  http_endpoint               = "enabled"
  http_tokens                 = "required"
  http_put_response_hop_limit = 1
}

  key_name = aws_key_pair.generated_key.key_name

  vpc_security_group_ids = [aws_security_group.web_sg.id]

  # Installation script
  user_data = base64encode(<<-EOF
              #!/bin/bash

              yum update -y
              yum install -y httpd
              systemctl start httpd
              systemctl enable httpd


              TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")

              INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)

              PRIVATE_IP=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/local-ipv4)

              echo "<h1>Welcome to Web Server</h1>" > /var/www/html/index.html
              echo "<p><b>Instance ID:</b> $INSTANCE_ID</p>" >> /var/www/html/index.html
              echo "<p><b>Private IP:</b> $PRIVATE_IP</p>" >> /var/www/html/index.html

              echo "<h1>Health Check Page</h1>" > /var/www/html/health.html
              EOF
)

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name = "Web-template"
    }
  }
}


#resource "aws_instance" "web_from_template" {

 # launch_template {
 #   id      = aws_launch_template.web_template.id
 #   version = "$Latest"
 # }

 # subnet_id = aws_subnet.private_subnet_1.id

 # tags = {
  #  Name = "Web-Server"
 # }
#}


#######################################################################################################


# Load Balancer SG
resource "aws_security_group" "alb_sg" {
  name        = "ALB-SG"
  vpc_id      = aws_vpc.main.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}


# Create ALB
resource "aws_lb" "web_alb" {
  name               = "Web-ALB"
  internal           = false # Internet-facing
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = [aws_subnet.public_subnet_1.id, aws_subnet.public_subnet_2.id] # חייב לפחות 2 Subnets ציבוריים
}

# Create Target Group
resource "aws_lb_target_group" "web_tg" {
  name     = "Web-Target-Group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  deregistration_delay = 30


  health_check {
    path                = "/health.html"
    interval            = 10
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
  }
}

# Port 80 Listener
resource "aws_lb_listener" "web_listener" {
  load_balancer_arn = aws_lb.web_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.web_tg.arn
  }
}


# Create Auto Scaling Policy
resource "aws_autoscaling_group" "web_asg" {
  name                = "Web-ASG"
  desired_capacity    = 2
  max_size            = 4
  min_size            = 1
  target_group_arns   = [aws_lb_target_group.web_tg.arn]
  vpc_zone_identifier = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id] # פריסה ב-Private Subnets


  launch_template {
    id      = aws_launch_template.web_template.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "Web-Server-ASG"
    propagate_at_launch = true
  }
}

# 30% auto scaling set up
resource "aws_autoscaling_policy" "cpu_scaling" {
  name                   = "CPU-Scaling-Policy"
  autoscaling_group_name = aws_autoscaling_group.web_asg.name
  policy_type            = "TargetTrackingScaling"
  estimated_instance_warmup = 60

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 30.0
  }
}



# Create Bucket
resource "aws_s3_bucket" "web_content" {
  bucket = "my-s3-devops-content"
}

# Bucket Policy
resource "aws_s3_bucket_policy" "allow_bastion_upload" {
  bucket = aws_s3_bucket.web_content.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowBastionUpload"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:PutObject"
        Resource  = "${aws_s3_bucket.web_content.arn}/*"
        Condition = {
          IpAddress = {
            "aws:SourceIp" = "${aws_instance.bastion_host.private_ip}/32"
          }
        }
      }
    ]
  })
}




# יצירת Role עבור ה-EC2
resource "aws_iam_role" "bastion_role" {
  name = "BastionS3Upload"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
    }]
  })
}

# הוספת הרשאת כתיבה לבאקט
resource "aws_iam_role_policy" "s3_write_policy" {
  name = "S3WritePolicy"
  role = aws_iam_role.bastion_role.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["s3:PutObject", "s3:ListBucket"]
      Resource = [
        aws_s3_bucket.web_content.arn,
        "${aws_s3_bucket.web_content.arn}/*"
      ]
    }]
  })
}


resource "aws_iam_instance_profile" "bastion_profile" {
  name = "bastion_profile"
  role = aws_iam_role.bastion_role.name
}