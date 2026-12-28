import json
import os
import uuid
from datetime import datetime, timezone
import boto3

s3 = boto3.client("s3")
dynamodb = boto3.resource("dynamodb")

TABLE_NAME = os.environ.get("TABLE_NAME", "")


def parse_invoice_mock(bucket: str, key: str, content: str) -> dict:
    """Lightweight placeholder parser before wiring Amazon Textract."""
    lines = [line.strip() for line in content.splitlines() if line.strip()]
    vendor = lines[0] if lines else "Unknown Vendor"
    amount = "0.00"
    for line in lines:
        if line.lower().startswith("total:"):
            amount = line.split(":", 1)[1].strip()
            break

    return {
        "vendor": vendor,
        "amount": amount,
        "source_bucket": bucket,
        "source_key": key,
    }


def lambda_handler(event, context):
    table = dynamodb.Table(TABLE_NAME)
    processed = 0

    for record in event.get("Records", []):
        bucket = record["s3"]["bucket"]["name"]
        key = record["s3"]["object"]["key"]

        obj = s3.get_object(Bucket=bucket, Key=key)
        content = obj["Body"].read().decode("utf-8", errors="replace")

        parsed = parse_invoice_mock(bucket, key, content)
        invoice_id = str(uuid.uuid4())

        table.put_item(
            Item={
                "invoice_id": invoice_id,
                "vendor": parsed["vendor"],
                "amount": parsed["amount"],
                "source_bucket": bucket,
                "source_key": key,
                "status": "PARSED_MOCK",
                "processed_at": datetime.now(timezone.utc).isoformat(),
            }
        )
        processed += 1

    return {
        "statusCode": 200,
        "body": json.dumps({"processed_invoices": processed}),
    }
