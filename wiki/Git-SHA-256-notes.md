# Git SHA-256 Notes

`radiofreelove/civicdesk` is initialized with Git's native SHA-256 object format (`git init --object-format=sha256`).

## How to verify locally

```sh
git rev-parse --show-object-format
# sha256

git rev-parse HEAD
# 64 lowercase hex characters instead of 40
```

## Why SHA-256 here

1. **Matches the rest of the integrity stack:** Route cards already record 64-hex SHA-256 digests (`RouteCard.contentDigest()`), `tools/watch` fingerprints `.gov` pages and PDFs with SHA-256, and Cloudflare Workers Static Assets keys its upload manifest by truncated SHA-256 hashes.
2. **Modern GitHub support:** GitHub supports SHA-256 repositories natively, and recent Git versions (`>= 2.42`) interoperate cleanly over HTTPS and SSH.

## Operational caveats to watch for

If you run forks, CI tooling, or third-party integrations against this repository, keep these practical constraints in mind:

- **Git version floor:** Older Git clients (especially older distro LTS builds or embedded git libraries) assume 40-char SHA-1 OIDs and fail to clone SHA-256 repos. Use modern Git (`git --version >= 2.45`).
- **GitHub Actions checkout pin:** `actions/checkout` v7.0.1 (pinned by full commit SHA `3d3c42e5aac5ba805825da76410c181273ba90b1` in [.github/workflows/ci.yml](../.github/workflows/ci.yml)) handles SHA-256 repositories properly. Older checkout actions or scripts regex-matching `[0-9a-f]{40}` on `GITHUB_SHA` will break.
- **No mixed-object sub-history:** You cannot push a SHA-1 clone into a SHA-256 GitHub repository or cherry-pick raw object IDs across formats without re-importing patches.
- **GitHub Wiki edge case:** GitHub initializes `<repo>.wiki.git` separately when the first wiki page is saved in the GitHub UI. See [Verify it yourself](Verify-it-yourself.md) and [Owner setup checklist](../docs/setup/accounts.md) if `wiki-sync.yml` reports that the wiki remote has not been created yet.

See also [ADR-0005](../docs/decisions/0005-sha256-git-object-format.md).
