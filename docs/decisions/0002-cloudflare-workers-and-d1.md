# 0002: Host on Cloudflare Workers Static Assets, D1 Free, and GitHub Actions

Date: 2026-12-18
Status: Accepted

## Context

An earlier draft proposed Firebase Hosting + Cloud Run. Both require Google Cloud Blaze billing and Artifact Registry container storage sharing the same Google Cloud billing account as the owner's `$40.00/month` Google AI Ultra pool, creating uncapped bandwidth and storage overage risk outside AI Studio spend limits.

## Decision

Host CivicDesk's static assets and `/ask`, `/resolve`, and `/healthz` endpoints on Cloudflare Workers Free (`civicdesk-site`), enforce per-IP rate limiting (`ASK_RATE_LIMITER`, 10 requests per 60 seconds on both `POST /ask` and `POST /resolve`), disable Worker observability logs and traces (`observability.enabled: false`, `logs.enabled: false`, `traces.enabled: false`), track daily and monthly micro-dollar totals in Cloudflare D1 Free (`civicdesk-ledger`) with fail-closed read handling, store reviewed route cards as Git JSON files, and run CI, reproducible `npm ci` lockfile deploys, and weekly source checks on public GitHub Actions runners.

## Consequences

- The dedicated CivicDesk GCP project enables only `generativelanguage.googleapis.com` under a `$5.00` AI Studio cap.
- Static assets are unlimited and `$0.00`; Workers Free (`100k` dynamic requests/day) and D1 Free (`5M` reads/day, `100k` writes/day) fail closed instead of incurring overage fees.
- Cloudflare R2 and Supabase are excluded to stay free of paid subscriptions and database inactivity pauses.
