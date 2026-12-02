output "bucket_arn" {
  value = aws_s3_bucket.web_content.arn
}

output "bucket_name" {
  value = aws_s3_bucket.web_content.id
}
