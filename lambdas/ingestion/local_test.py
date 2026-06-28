# Local smoke test for the ingestion logic.

import os
import json
import argparse
from pathlib import Path

from dotenv import load_dotenv

from mover import find_top_mover, previous_weekday


ENV_PATH = Path(__file__).resolve().parents[2] / ".env"


def load_api_key() -> str:
    load_dotenv(ENV_PATH)

    api_key = os.getenv("MASSIVE_API_KEY")
    if not api_key:
        raise RuntimeError(
            f"MASSIVE_API_KEY not found. Expected it in {ENV_PATH}"
        )

    return api_key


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

    api_key = load_api_key()
    result = find_top_mover(args.date, api_key)

    print("\nTop mover result:")
    print(json.dumps(result["topMover"], indent=2))

    print("\nFull ranked results:")
    print(json.dumps(result["allResults"], indent=2))


if __name__ == "__main__":
    main()
