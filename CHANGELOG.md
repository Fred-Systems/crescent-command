# Changelog

## 1.1.0 — 2026-12-04

- Reworked every menu and the HUD in a Material 3-inspired Godot design system with tonal
  colors, elevated cards, chips and a consistent type scale.
- Made all menus scrollable and added compact/tiny responsive HUD layouts for 2.8-inch
  landscape phones; no fixed panels exceed the viewport.
- Added in-app update check against GitHub Releases, APK download with progress, and direct
  install via AndroidRuntime/JavaClassWrapper. The release key is unchanged.
- Declared INTERNET and REQUEST_INSTALL_PACKAGES permissions only.

## 1.0.0 — 2026-12-04

First complete release of Crescent Command.

- Added original identity, logo, UI theme and procedural art/audio generation pipeline.
- Added 22 distinct maps, 24 buildings, 14 weapons and 12 campaign operations.
- Added six AI personalities and four difficulty profiles.
- Added skirmish, custom, sandbox and tutorial modes with touch-first controls.
- Added flux/ore economy, connected networks, pods, projectiles, fog of war, shields,
  upgrades, research, repair and three objective types.
- Added persistent settings, progression, achievements and three save slots.
- Added 51 headless automated tests and four content validators.
- Added permanent JKS release signing, encrypted backup, fingerprint records and a
  repeatable `build-release.sh` that refuses to use any other signing identity.
- Built signed release APK 1.0.0 (versionCode 1).
- Project licensed under GPL-3.0-only, including generated art, audio and content.
