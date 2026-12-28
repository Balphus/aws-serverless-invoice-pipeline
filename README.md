## Architecture Overview

![AWS Serverless Invoice Pipeline Graph](Serverless%20structure%20graph.jpeg)

Incoming invoices land in **Amazon S3**, triggering a **Python AWS Lambda** function that extracts metadata (currently a mock parser, designed for Textract) and writes records to **Amazon DynamoDB**. Failed events route to an **Amazon SQS Dead-Letter Queue (DLQ)** with **Amazon CloudWatch** alarms for visibility, and all resources are provisioned via **Terraform** using least-privilege IAM roles.
