# 0005: Initialize public repository with SHA-256 Git object format

Date: 2026-12-17
Status: Accepted

## Context

GitHub added public preview support for SHA-256 Git repositories in December 2026, eliminating SHA-1 collision weaknesses. The repository format must be set permanently at repository creation (`radiofreelove/civicdesk` was created as SHA-256).

## Decision

Initialize local clones with `git init --object-format=sha256` and ensure `tools/repo_check` and GitHub Actions (`actions/checkout` v7.0.1+) accept 64-character hexadecimal commit SHAs alongside 40-character upstream action SHAs.

## Consequences

- Requires Git `>= 2.30` (`>= 2.41` for cloning empty repositories).
- GitHub Actions workflows pin actions using 40-char SHAs where upstream actions reside in SHA-1 repos and 64-char SHAs for SHA-256 repos (`WorkflowSecurityCheck` accepts both lengths).
