"""
Ingestion Lambda entrypoint.

Triggered daily by EventBridge. Fetches the watchlist from the Massive API,
computes the largest absolute mover for the target day, and writes that
"winner" into DynamoDB.

Environment variables:
- TABLE_NAME          (required) DynamoDB table to write to.
- MASSIVE_SECRET_ARN  (required) Secrets Manager secret holding the API key.
- MOVER_PARTITION     Optional. Partition key value for all winners. Default "MOVER".
"""

import os
import json
from decimal import Decimal
from typing import Any

import boto3

from mover import find_top_mover, previous_weekday


# Reused across warm invocations.
_dynamodb = boto3.resource("dynamodb")
_secrets = None  # lazily created only if Secrets Manager is used


def get_api_key() -> str:
    """
    Resolve the Massive API key from Secrets Manager (MASSIVE_SECRET_ARN).
    """

    secret_arn = os.environ.get("MASSIVE_SECRET_ARN")
    if not secret_arn:
        raise RuntimeError("MASSIVE_SECRET_ARN environment variable is not set.")

    global _secrets
    if _secrets is None:
        _secrets = boto3.client("secretsmanager")

    secret = _secrets.get_secret_value(SecretId=secret_arn)
    raw = secret["SecretString"]

    # Support both a bare string and a JSON blob
    try:
        parsed = json.loads(raw)
        return parsed.get("MASSIVE_API_KEY", raw) if isinstance(parsed, dict) else raw
    except json.JSONDecodeError:
        return raw


def _to_decimal(value: Any) -> Any:
    # DynamoDB rejects float so convert to Decimal
    if isinstance(value, float):
        return Decimal(str(value))
    return value


def store_top_mover(table_name: str, target_date: str, top_mover: dict[str, Any]) -> dict[str, Any]:
    """
    Persist the day's winning stock.

    The table is keyed on (pk, date). We use a single constant partition for all
    winners so the retrieval API can query the most recent N days cheaply.
    """

    partition = os.environ.get("MOVER_PARTITION", "MOVER")

    item = {
        "pk": partition,
        "date": target_date,
        "ticker": top_mover["ticker"],
        "percentChange": _to_decimal(top_mover["percentChange"]),
        "absolutePercentChange": _to_decimal(top_mover["absolutePercentChange"]),
        "closePrice": _to_decimal(top_mover["closePrice"]),
        "openPrice": _to_decimal(top_mover["openPrice"]),
    }

    table = _dynamodb.Table(table_name)
    table.put_item(Item=item)

    return item


def lambda_handler(event: dict[str, Any] | None, context: Any = None) -> dict[str, Any]:
    """
    EventBridge entrypoint.

    Optional event override: {"date": "YYYY-MM-DD"} to backfill a specific day.
    Defaults to the most recent weekday.
    """

    event = event or {}

    table_name = os.environ.get("TABLE_NAME")
    if not table_name:
        raise RuntimeError("TABLE_NAME environment variable is not set.")

    target_date = event.get("date") or previous_weekday()
    api_key = get_api_key()

    print(f"Computing top mover for {target_date} -> table {table_name}")

    result = find_top_mover(target_date, api_key)
    top_mover = result["topMover"]

    stored = store_top_mover(table_name, target_date, top_mover)

    print(
        f"Stored top mover: {stored['ticker']} "
        f"({stored['percentChange']}%) on {target_date}"
    )

    return {
        "statusCode": 200,
        "date": target_date,
        "topMover": {
            "ticker": stored["ticker"],
            "percentChange": float(stored["percentChange"]),
            "closePrice": float(stored["closePrice"]),
        },
    }
