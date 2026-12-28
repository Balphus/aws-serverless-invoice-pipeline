output "s3_bucket_name" {
  description = "Name of the S3 bucket for raw invoices"
  value       = aws_s3_bucket.invoices.id
}

output "dynamodb_table_name" {
  description = "Name of the DynamoDB table storing parsed invoice records"
  value       = aws_dynamodb_table.invoice_records.name
}

output "sqs_dlq_url" {
  description = "URL of the SQS Dead-Letter Queue"
  value       = aws_sqs_queue.invoice_dlq.url
}
