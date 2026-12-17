# Owner setup checklist

These steps require owner credentials and are never automated by agents without explicit sign-off:

## 1. Dedicated Google AI Studio project (`$5.00` cap)

1. Create a dedicated Google Cloud / AI Studio project for CivicDesk under the same Cloud Billing account where your `$40/month` Google AI Ultra developer credits are claimed.
2. Enable only the Generative Language API (`generativelanguage.googleapis.com`). Do not enable Firebase Hosting, Cloud Run, or Artifact Registry.
3. Set the AI Studio monthly spend cap to `$5.00` (and keep Chairside's Google caps aligned so total combined exposure stays within `$40.00`).
4. Add the resulting paid-tier key as the `GEMINI_API_KEY` secret on the `civicdesk-site` Cloudflare Worker (`Workers & Pages -> civicdesk-site -> Settings -> Variables and Secrets`) and optionally in GitHub Actions secrets for automated weekly `watch.yml` runs.

## 2. Cloudflare Worker deployment secret (for GitHub Actions deploys)

1. Create a scoped Cloudflare API token with only `Workers Scripts: Edit` and `D1: Edit` permissions on account `92589f29386406d94475e596ed8c09b8`.
2. Save it in GitHub repository settings under `Settings -> Secrets and variables -> Actions -> CLOUDFLARE_API_TOKEN` so manual `workflow_dispatch` runs of `site-deploy.yml` succeed.

## 3. Initialize the GitHub Wiki (one-time click)

GitHub creates a repository's `.wiki.git` remote only after the first page is saved in the web UI:

1. Open `https://github.com/radiofreelove/civicdesk/wiki` and click **Create the first page** then **Save page**.
2. Trigger `.github/workflows/wiki-sync.yml` via `workflow_dispatch` (or push a change under `wiki/`) to sync all 14 pages from `wiki/`.

## 4. Promote apex `civicdesk.net` after Phase 2 sign-off

1. Complete Utah calibration (`>= 95%` accuracy, `100%` danger recall) and accessibility walkthrough.
2. Add `{ "pattern": "civicdesk.net", "custom_domain": true }` to `edge/wrangler.jsonc` and attach `civicdesk.net` to `civicdesk-site`.
