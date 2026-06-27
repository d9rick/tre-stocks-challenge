import os
import time
import json
import argparse
from datetime import date, timedelta
from pathlib import Path
from typing import Any

import requests
from dotenv import load_dotenv


WATCHLIST = ["AAPL", "MSFT", "GOOGL", "AMZN", "TSLA", "NVDA"]

SECS_BETWEEN_REQUESTS = 13 # enough time to avoid rate limit of 5 reqs/min

ENV_PATH = Path(__file__).resolve().parents[2] / ".env"

BASE_URL = "https://api.massive.com"

def load_api_key() -> str:
    load_dotenv(ENV_PATH)

    api_key = os.getenv("MASSIVE_API_KEY")
    if not api_key:
        raise RuntimeError(
            f"MASSIVE_API_KEY not found. Expected it in {ENV_PATH}"
        )

    return api_key


def fetch_daily_open_close(
    ticker: str,
    target_date: str,
    api_key: str,
    retries: int = 3,
    timeout: int = 15,
) -> dict[str, Any]:
    """
    Fetch daily open/close data for a ticker on a specific date.

    Massive endpoint:
    GET /v1/open-close/{stocksTicker}/{date}
    """

    url = f"{BASE_URL}/v1/open-close/{ticker}/{target_date}"

    params = {
        "adjusted": "true",
        "apiKey": api_key,
    }

    last_error = None

    # attempt to fetch
    for attempt in range(1, retries + 1):
        try:
            response = requests.get(url, params=params, timeout=timeout)

            if response.status_code == 429:
                wait_seconds = 60 # let the limit refresh
                print(
                    f"[attempt {attempt}] Rate limited for {ticker}. "
                    f"Waiting {wait_seconds}s..."
                )
                time.sleep(wait_seconds)
                continue

            response.raise_for_status()
            data = response.json()

            if data.get("status") in {"ERROR", "NOT_FOUND"}:
                raise RuntimeError(f"API returned error for {ticker}: {data}")

            return data

        except requests.RequestException as exc:
            last_error = exc
            wait_seconds = 2 ** attempt
            print(
                f"[attempt {attempt}] Failed to fetch {ticker}: {exc}. "
                f"Waiting {wait_seconds}s..."
            )
            time.sleep(wait_seconds)

    raise RuntimeError(
        f"Failed to fetch {ticker} after {retries} attempts: {last_error}"
    )


def calculate_percent_change(open_price: float, close_price: float) -> float:
    if open_price == 0:
        raise ValueError("Open price cannot be zero")

    return ((close_price - open_price) / open_price) * 100


def normalize_daily_result(ticker: str, target_date: str, raw: dict[str, Any]) -> dict[str, Any]:
    """
    Extract the fields we care about from Massive's response.

    Expected useful fields:
    - open
    - close
    - symbol
    - from
    """

    open_price = raw.get("open")
    close_price = raw.get("close")

    if open_price is None or close_price is None:
        raise RuntimeError(
            f"Missing open/close for {ticker} on {target_date}. "
            f"Raw response: {json.dumps(raw, indent=2)}"
        )

    open_price = float(open_price)
    close_price = float(close_price)
    percent_change = calculate_percent_change(open_price, close_price)

    return {
        "date": raw.get("from", target_date),
        "ticker": raw.get("symbol", ticker),
        "openPrice": round(open_price, 4),
        "closePrice": round(close_price, 4),
        "percentChange": round(percent_change, 4),
        "absolutePercentChange": round(abs(percent_change), 4),
    }


def find_top_mover(target_date: str) -> dict[str, Any]:
    api_key = load_api_key()

    results = []

    for ticker in WATCHLIST:
        print(f"Fetching {ticker} for {target_date}...")
        
        # sleep to avoid rate limit
        time.sleep(SECS_BETWEEN_REQUESTS)

        try:
            raw = fetch_daily_open_close(ticker, target_date, api_key)
            normalized = normalize_daily_result(ticker, target_date, raw)
            results.append(normalized)

        except Exception as exc:
            print(f"Skipping {ticker}: {exc}")

    if not results:
        raise RuntimeError("No valid stock results were returned")

    top_mover = max(results, key=lambda item: item["absolutePercentChange"])

    return {
        "date": target_date,
        "watchlist": WATCHLIST,
        "topMover": top_mover,
        "allResults": sorted(
            results,
            key=lambda item: item["absolutePercentChange"],
            reverse=True,
        ),
    }


def previous_weekday() -> str:
    """
    Returns the most recent likely trading weekday.

    This does not account for market holidays, but it is good enough
    for a local first test.
    """

    current = date.today() - timedelta(days=1)

    while current.weekday() >= 5:  # 5 = Saturday, 6 = Sunday
        current -= timedelta(days=1)

    return current.isoformat()


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Test Massive API and calculate the top absolute stock mover."
    )

    parser.add_argument(
        "--date",
        default=previous_weekday(),
        help="Date to check in YYYY-MM-DD format. Defaults to previous weekday.",
    )

    args = parser.parse_args()

    result = find_top_mover(args.date)

    print("\nTop mover result:")
    print(json.dumps(result["topMover"], indent=2))

    print("\nFull ranked results:")
    print(json.dumps(result["allResults"], indent=2))


if __name__ == "__main__":
    main()