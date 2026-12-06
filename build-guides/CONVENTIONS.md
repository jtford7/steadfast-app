# CONVENTIONS

## Repo layout (the app repo, not this business repo)
```
steadfast-app/
  build-guides/          ← these files
  plan/                  ← the project plan, brand notes, inspiration content, design mockups
  lib/                   ← Flutter/Dart
    features/<feature>/  ← one folder per feature (onboarding, partner, carousel, settings)
    platform/            ← Dart side of platform channels only
  ios/Runner/            ← Swift host app
  ios/<Extension>/       ← one folder per Apple extension (DeviceActivityMonitor, filter, etc.)
  android/app/src/main/kotlin/.../  ← Kotlin native modules
  backend/               ← schema, functions
  dashboard/             ← web dashboard
```

## Naming
- Dart: `snake_case.dart` files, `UpperCamel` classes.
- Swift/Kotlin: `UpperCamel` types.
- Platform channel names: `steadfast/<area>` (e.g. `steadfast/protection`).
- Backend event types: `snake_case`, matching the list in ARCHITECTURE.md exactly.

## How to work with AI on this code
- Start every session by giving the AI `ARCHITECTURE.md`, `PLATFORM-QUIRKS.md`, and this file.
- **iOS Screen Time code:** ask the AI to name the exact Apple framework and type for every
  call. Compile it and test on a real iPhone before you believe it. The Simulator doesn't
  count.
- One feature per session. End each session by writing what you learned into
  `PLATFORM-QUIRKS.md` or `DECISIONS.md`.
- Commit after every working step, with plain messages ("iOS: detect auth revoked").
