resource "aws_s3_bucket" "web_content" {
  bucket = var.bucket_name
}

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
            "aws:SourceIp" = "${var.bastion_private_ip}/32"
          }
        }
      }
    ]
  })
}
