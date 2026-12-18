# Owner setup checklist

These steps require owner credentials and are never automated by agents without explicit sign-off:

## 1. Dedicated Google AI Studio project (`$5.00` cap)

1. Create a dedicated Google Cloud / AI Studio project for CivicDesk under the same Cloud Billing account where your `$40/month` Google AI Ultra developer credits are claimed.
2. Enable only the Generative Language API (`generativelanguage.googleapis.com`). Do not enable Firebase Hosting, Cloud Run, or Artifact Registry.
3. Set the AI Studio monthly spend cap to `$5.00` (and keep Chairside's Google caps aligned so total combined exposure stays within `$40.00`).
4. Add the resulting paid-tier key as the `GEMINI_API_KEY` secret on the `civicdesk-site` Cloudflare Worker (`Workers & Pages -> civicdesk-site -> Settings -> Variables and Secrets`) and optionally in GitHub Actions secrets for automated weekly `watch.yml` runs.

## 2. Cloudflare Worker deployment secret (for GitHub Actions deploys)

1. Create a scoped Account API token on account `92589f29386406d94475e596ed8c09b8` with only `Workers Scripts: Write` (or `Edit` on User tokens) and `D1: Write` (or `Edit`) permissions. No Zone permissions are needed once custom domains are attached.
2. Save it in GitHub repository settings under `Settings -> Secrets and variables -> Actions -> CLOUDFLARE_API_TOKEN` so manual `workflow_dispatch` runs of `site-deploy.yml` succeed.

## 3. Initialize the GitHub Wiki (one-time click)

GitHub creates a repository's `.wiki.git` remote only after the first page is saved in the web UI:

1. Open `https://github.com/radiofreelove/civicdesk/wiki` and click **Create the first page** then **Save page**.
2. Trigger `.github/workflows/wiki-sync.yml` via `workflow_dispatch` (or push a change under `wiki/`) to sync all 14 pages from `wiki/`.

## 4. Apex `civicdesk.net` and `preview.civicdesk.net` custom domains

1. Both `{ "pattern": "civicdesk.net", "custom_domain": true }` and `{ "pattern": "preview.civicdesk.net", "custom_domain": true }` are configured in `edge/wrangler.jsonc` and attached to `civicdesk-site`.
2. `preview.civicdesk.net` serves `X-Robots-Tag: noindex, nofollow`, while apex `civicdesk.net` omits `X-Robots-Tag` for public indexing.

## 5. Canonical redirect for `www.civicdesk.net`

1. In Cloudflare DNS for `civicdesk.net`, a proxied `AAAA` record for `www` points to `100::` (the RFC 6666 discard placeholder used consistently alongside apex and preview Worker records, with all traffic handled by the Redirect Rule).
2. In `Rules -> Redirect Rules`, the `www-to-apex` 301 Redirect Rule matches hostname `www.civicdesk.net` (covering both HTTP and HTTPS via Universal SSL and existing CAA records) and redirects to `https://civicdesk.net` plus the original path with **Preserve query string** enabled (for example `https://www.civicdesk.net/about?x=1` -> `https://civicdesk.net/about?x=1`).
