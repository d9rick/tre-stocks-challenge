# TRE Watchlist — Serverless Top-Movers Pipeline

A fully automated, serverless pipeline that wakes up daily, finds the single
biggest daily mover (by absolute % change) from a fixed tech watchlist, stores
the winner in DynamoDB, and serves the history on a public dashboard.

**Watchlist:** `AAPL`, `MSFT`, `GOOGL`, `AMZN`, `TSLA`, `NVDA`

## Architecture

```
                    ┌─────────────────┐
  EventBridge  ───▶ │ Ingestion Lambda│ ──▶ Massive API (daily open/close)
  (daily cron)      └────────┬────────┘
                             │ writes winner
                             ▼
                     ┌───────────────┐
                     │   DynamoDB    │  (pk=MOVER, sort=date)
                     └───────┬───────┘
                             │ reads last 7 days
                             ▼
   Browser ──▶ CloudFront ──▶ S3 (SPA)      API Gateway ──▶ API Lambda
                                    └── GET /movers ────────────┘
```

- **Ingestion** (`lambdas/ingestion`) — EventBridge triggers it daily. It fetches
  each ticker's open/close from the Massive API, computes `((close-open)/open)*100`,
  picks the largest absolute mover, and writes it to DynamoDB.
- **Retrieval API** (`lambdas/api`) — API Gateway `GET /movers` → Lambda → returns
  the last 7 stored winners as JSON.
- **Frontend** (`frontend`) — a React/Vite SPA on S3, served over HTTPS via
  CloudFront. Shows the mover history as a color-coded table with inline move bars,
  marks weekend gaps as "Market closed," lets you filter by ticker, and charts the
  visible daily swings.

Ingestion and retrieval are **separate Lambdas** with **separate least-privilege
IAM roles** (ingestion can only `PutItem` + read the secret; the API can only
`Query`).

## Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/downloads) ≥ 1.6
- [AWS CLI](https://aws.amazon.com/cli/) configured with a named profile
- [Node.js](https://nodejs.org/) ≥ 18 (for the frontend build)
- Python 3.12 + `pip` (Terraform builds the ingestion Lambda package locally)
- A free [Massive](https://massive.com) API key
- **Windows + PowerShell** — the Lambda packaging and frontend deploy steps run
  through `local-exec` PowerShell scripts (`build.ps1`, `deploy.ps1`).

## Deploy

```powershell
# 1. Provide the Massive API key (either option; both feed var.massive_api_key)
#    a) a gitignored auto-loaded tfvars file (no prompt, nothing to type):
cd terraform
Copy-Item secrets.auto.tfvars.example secrets.auto.tfvars   # then paste your key
#    b) or an environment variable:
$env:TF_VAR_massive_api_key = "your-massive-api-key"

# 2. From the terraform/ directory
terraform init
terraform apply
```

`terraform apply` provisions everything and, as its final step, builds the SPA
with the live API URL, syncs it to S3, and invalidates CloudFront. When it
finishes, grab the URLs:

```powershell
terraform output frontend_url    # public dashboard (CloudFront)
terraform output api_movers_url   # GET /movers endpoint
```

> First `apply` creates a CloudFront distribution, which can take a few minutes
> to finish propagating before the URL serves content.

### Backfilling a specific day

Ingestion normally targets the previous weekday. To (re)ingest a specific date:

```powershell
aws lambda invoke --function-name tre-stocks-challenge-ingestion `
  --payload '{\"date\":\"2026-06-26\"}' out.json --profile <your-profile>
```

## Configuration

| Where      | Variable              | Default              | Purpose                                       |
| ---------- | --------------------- | -------------------- | --------------------------------------------- |
| Terraform  | `massive_api_key`     | — (required)         | Massive API key, via `TF_VAR_massive_api_key` |
| Terraform  | `aws_region`          | `us-east-2`          | Region for all resources                      |
| Terraform  | `aws_profile`         | `pennymac`           | Local AWS CLI profile                         |
| Terraform  | `schedule_expression` | `cron(0 23 * * ? *)` | Daily ingestion time (UTC)                    |
| API Lambda | `DAYS`                | `7`                  | How many recent days `/movers` returns        |
| Frontend   | `VITE_API_URL`        | api output           | Baked into the SPA at build time              |

The Massive key is stored in **AWS Secrets Manager** and read by the ingestion
Lambda at runtime — it is never placed in an environment variable or committed.

## API

`GET /movers` →

```json
{
  "count": 2,
  "movers": [
    {
      "date": "2026-06-29",
      "ticker": "TSLA",
      "percentChange": 7.87,
      "closePrice": 411.84,
      "openPrice": 381.79,
      "absolutePercentChange": 7.87
    }
  ]
}
```

Responses set `Cache-Control: public, max-age=300` and permissive CORS so the
SPA can call the API directly.

## Error handling & robustness

- **API failures / rate limits** — the ingestion client retries with exponential
  backoff, and on HTTP 429 it waits a full minute for the limit to refresh
  (`lambdas/ingestion/mover.py`). Requests are also spaced out to stay under the
  free tier's 5 req/min ceiling.
- **Partial failures** — if a single ticker fails, it's skipped and the run
  proceeds with the rest; the day is only failed if _every_ ticker fails.
- **Weekends** — Saturdays/Sundays have no market data, so nothing is stored;
  the frontend renders those gaps as "Market closed."

## Project structure

```
terraform/
  main.tf                # composes the modules
  modules/
    dynamodb/            # movers table
    ingestion/           # EventBridge + ingestion Lambda + Secrets Manager
    api/                 # API Gateway + retrieval Lambda
    frontend/            # S3 + CloudFront + build/deploy
lambdas/
  ingestion/             # daily "top mover" logic
  api/                   # GET /movers handler
frontend/                # React/Vite SPA
.github/workflows/       # CI/CD (frontend deploy)
```

## Trade-offs & notes

- **1-day ingestion lag** — the job stores the _previous_ weekday's winner, so the
  most recent trading day appears after the next run. This keeps the logic simple
  and avoids racing the market close.
- **Holidays** — `previous_weekday()` skips weekends but not market holidays; on a
  holiday every ticker 404s and nothing is stored (the frontend only flags
  weekends as closed). A US-market-holiday calendar would close this gap.
- **CORS `*`** — the API allows any origin to avoid a dependency cycle between the
  API and the frontend URL. It could be tightened to the CloudFront domain.
- **Deploy on Windows** — packaging/deploy run via PowerShell `local-exec`. CI
  (below) performs the frontend deploy on Linux runners instead.
