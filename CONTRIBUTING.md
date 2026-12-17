# Contributing to CivicDesk

CivicDesk helps people find the right government office without giving legal advice or exposing visitor data.

## Before you open a pull request

1. Read [AGENTS.md](AGENTS.md) and [docs/plain-language-and-rules.md](docs/plain-language-and-rules.md).
2. Run the full workspace check locally:
   - `dart pub get`
   - `dart format --output=none --set-exit-if-changed .`
   - `dart analyze --fatal-infos`
   - `dart test` across every package
   - `dart run packages/civicdesk_rules/bin/check_copy.dart --cards routes`
   - `dart run tools/repo_check/bin/repo_check.dart`
3. Any change to a route card in `routes/` must cite an official primary `.gov` or state court source URL and preserve plain-language rules.

## Note on SHA-256 Git history

This repository uses Git with SHA-256 object IDs (64-character hex hashes). Use Git 2.30 or newer (2.41 or newer recommended).
