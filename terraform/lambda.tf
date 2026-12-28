# Supakuoja src/handler.py į ZIP archyvą deployment'ui
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/../src/handler.py"
  output_path = "${path.module}/lambda_function.zip"
}

# 1. AWS Lambda funkcija su SQS Dead-Letter Queue
resource "aws_lambda_function" "invoice_parser" {
  function_name    = "${var.project_name}-parser-${var.environment}"
  role             = aws_iam_role.lambda_exec.arn
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      TABLE_NAME = aws_dynamodb_table.invoice_records.name
    }
  }

  dead_letter_config {
    target_arn = aws_sqs_queue.invoice_dlq.arn
  }

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}

# 2. Leidimas S3 iškviesti šią Lambda funkciją
resource "aws_lambda_permission" "allow_s3" {
  statement_id  = "AllowExecutionFromS3Bucket"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.invoice_parser.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.invoices.arn
}

# 3. S3 Event Notification (įkėlus failą paleidžia Lambda)
resource "aws_s3_bucket_notification" "invoice_upload" {
  bucket = aws_s3_bucket.invoices.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.invoice_parser.arn
    events              = ["s3:ObjectCreated:*"]
  }

  depends_on = [aws_lambda_permission.allow_s3]
}

# 4. CloudWatch Alarm – aliarmuoja, jei į DLQ įkrenta bent 1 nesėkmingas įvykis
resource "aws_cloudwatch_metric_alarm" "dlq_depth" {
  alarm_name          = "${var.project_name}-dlq-not-empty-${var.environment}"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 1
  metric_name         = "ApproximateNumberOfMessagesVisible"
  namespace           = "AWS/SQS"
  period              = 60
  statistic           = "Sum"
  threshold           = 0
  alarm_description   = "Triggers when failed invoice processing events land in the SQS DLQ."

  dimensions = {
    QueueName = aws_sqs_queue.invoice_dlq.name
  }

  tags = {
    Project     = var.project_name
    Environment = var.environment
  }
}
