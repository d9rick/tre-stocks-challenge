"""
Retrieval API Lambda.

Backs `GET /movers`. Reads the most recent winning stocks from DynamoDB and
returns them as JSON for the frontend.

Environment variables:
- TABLE_NAME       (required) DynamoDB table to read from.
- MOVER_PARTITION  Optional. Partition key value the winners are stored under. Default "MOVER".
- DAYS             Optional. How many recent days to return. Default 7.
- CORS_ORIGIN      Optional. Value for Access-Control-Allow-Origin. Default "*".
"""

import os
import json
from decimal import Decimal
from typing import Any

import boto3
from boto3.dynamodb.conditions import Key


_dynamodb = boto3.resource("dynamodb")
_table = _dynamodb.Table(os.environ["TABLE_NAME"])


def _json_default(value: Any) -> Any:
    """DynamoDB returns numbers as Decimal; render them as plain JSON numbers."""
    if isinstance(value, Decimal):
        # int if it's whole, else float
        return int(value) if value % 1 == 0 else float(value)
    raise TypeError(f"Object of type {type(value)} is not JSON serializable")


def _response(status: int, body: Any) -> dict[str, Any]:
    cors_origin = os.environ.get("CORS_ORIGIN", "*")
    return {
        "statusCode": status,
        "headers": {
            "Content-Type": "application/json",
            "Access-Control-Allow-Origin": cors_origin,
            "Access-Control-Allow-Methods": "GET,OPTIONS",
            "Cache-Control": "public, max-age=300",
        },
        "body": json.dumps(body, default=_json_default),
    }


def get_recent_movers(limit: int) -> list[dict[str, Any]]:
    """
    Return the most recent ``limit`` winners, newest first.

    All winners share one partition key, with the date as the sort key, so a
    single descending Query (ScanIndexForward=False) is the cheapest read.
    """

    partition = os.environ.get("MOVER_PARTITION", "MOVER")

    result = _table.query(
        KeyConditionExpression=Key("pk").eq(partition),
        ScanIndexForward=False,  # newest dates first
        Limit=limit,
    )

    items = result.get("Items", [])

    # Drop the internal partition key from the public payload.
    for item in items:
        item.pop("pk", None)

    return items


def lambda_handler(event: dict[str, Any] | None, context: Any = None) -> dict[str, Any]:
    event = event or {}

    # API Gateway sends a CORS preflight for browser requests.
    if event.get("httpMethod") == "OPTIONS":
        return _response(200, {})

    try:
        days = int(os.environ.get("DAYS", "7"))
        movers = get_recent_movers(days)
        return _response(200, {"count": len(movers), "movers": movers})

    except Exception as exc:  # noqa: BLE001 - surface a clean 500 to the client
        print(f"Error retrieving movers: {exc}")
        return _response(500, {"error": "Failed to retrieve movers"})
