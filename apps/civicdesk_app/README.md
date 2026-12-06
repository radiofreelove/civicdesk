# civicdesk_app

Standalone offline-first Flutter 3.50 native client for [CivicDesk](https://civicdesk.net), consuming `packages/civicdesk_core` and `assets/registry_bundle.json`.

This package is intentionally kept outside the root pure-Dart `pubspec.yaml` workspace so Cloudflare Workers Static Assets builds stay pure-Dart with zero Flutter SDK dependency.

## Features

- **Offline 3-State Rule Bundle:** Evaluates Oregon, Washington, and Utah workflows (`15` workflows, `15` Rung 5/6 statutory bridges, `9` declarative forms, `138` conformance scenarios verified before bundle export) strictly from `assets/registry_bundle.json`.
- **Civil Time & Statutory Calendars:** Uses `JurisdictionConfig.civilTime` (`PT` for Oregon/Washington, `MT` for Utah) and split Oregon (`ORS 187.010` / `ORS 174.120`), Utah (Pioneer Day), and Federal postal calendars.
- **Accessibility & Zero-Storage Privacy:** WCAG 2.2 AA + 7:1 AAA Light/Dark themes (`Courthouse Stone` / `Courthouse Night`), OS High Contrast support, RAM-only theme selection (OS System or offline NOAA `Solar Auto` with `AppLifecycleState.resumed` wake recheck), white-quiet-zone QR codes, encrypted `.civicbundle` support, and strictly scoped Quick Exit on `safety_sensitive: true` routes.

## Refreshing the Offline Bundle

Whenever `registry/` YAML files change, regenerate `assets/registry_bundle.json` from the repository root before analyzing or testing the app:

```bash
dart run packages/civicdesk_compiler/bin/build.dart --sync-app-bundle
```

## Analyze, Test & Run

Run these commands from `apps/civicdesk_app/`:

```bash
flutter pub get
flutter analyze --fatal-infos
flutter test
```

To run or build a native target locally:

```bash
flutter run
flutter build linux   # or apk / ios / macos / windows
```
