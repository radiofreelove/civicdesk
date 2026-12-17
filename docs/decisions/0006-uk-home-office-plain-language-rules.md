# 0006: Enforce UK Home Office accessibility and plain-language rules in CI

Date: 2026-12-17
Status: Accepted

## Context

Bureaucratic legal phrasing, idioms, dense walls of text, vague link labels, and voice-only contact info block neurodivergent, anxious, dyslexic, and deaf visitors before they ever reach an office counter.

## Decision

Encode nine deterministic rules from the UK Home Office Accessibility Posters into `packages/civicdesk_rules` and require zero findings across every route card (`check_copy.dart --cards routes`) and built HTML page (`site_test.dart`) on every pull request.

## Consequences

- Official legal terms like `"ex parte"` are rejected unless enclosed in double quotes, listed in `allowed_official_terms`, and defined in plain everyday English in the same paragraph.
- Any card listing a voice helpline must also provide SMS, TTY, webchat, or an online form.
