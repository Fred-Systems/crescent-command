# Testing Report

## Automated tests

```bash
/tmp/Godot_v4.3-stable_linux.arm64 --headless --path game res://tests/TestScene.tscn
/tmp/Godot_v4.7.2-stable_linux.arm64 --headless --path game res://tests/TestScene.tscn
```

Both engines report:

```
TESTS: 51 passed, 0 failed
```

Coverage:

- Content integrity: 24 buildings, 14 weapons, 22 maps, 6 personalities, 4 difficulties,
  12 campaign levels, all building sprites and core audio present, sane balance fields.
- Hex math: pixel↔hex round trip over a 17×17 grid, neighbor counts, distance symmetry.
- Maps: row widths, buildable starts, unique layouts, 22 maps initialize without errors.
- Economy: HQ flux production, ore production, harvester bonus, resource spend.
- Network: rejections for occupied/blocked/out-of-range sites, chain growth and connectivity.
- Pods: launch, flight simulation, landing, cost, duplicate rejection.
- Weapons: every one of the 14 weapons fires from a valid launcher and resolves impact;
  pulse bolts measurably damage the target.
- Shields/EMP: shield absorption and status disruption.
- AI: all six personalities run 40 simulated seconds and expand their networks.
- Save/load: serialization round trip, resource restoration, slot file and metadata.
- Victory: annihilation victory, HQ-loss defeat, survival victory, domination victory.
- UI smoke: all nine UI screens construct, camera transform, zoom clamping, tap resolution.
  The 1.1.0 UI pass added Material 3-style components, scrolling menus and compact/tiny HUD
  layouts; the same suite is run after the rewrite.

## Content validators

```bash
python3 tools/validate_maps.py      # 22 unique maps, valid starts, reachable ore
python3 tools/validate_art.py       # 47 valid PNGs, 24 unique building sprites
python3 tools/validate_audio.py     # 17 valid WAVs, durations, non-silence
python3 tools/validate_content.py   # campaign/AI/difficulty cross-reference
```

All pass.

## Manual/structural checks

- Main scene headless smoke test ran without runtime errors.
- APK ZIP integrity validated with Python `zipfile.testzip()` inside `build-release.sh`.
- `apksigner verify --print-certs` confirms the permanent signer certificate.
- `apkanalyzer` confirms package id `com.seleneworkshop.crescentcommand`, version `1.0.0`,
  `screenOrientation="0"` (landscape), target SDK 36, and no requested dangerous permissions.
- APK archive inspection confirms all 22 map JSONs, all data JSONs, all sprites, WAVs and
  compiled GDScript are present.

## Not performed

- No Android emulator image or physical device exists in the build environment; the
  installed `adb` binary is for a different CPU architecture. Installation and launch on
  an Android runtime were therefore not exercised.
- Audio was validated for format/duration/amplitude, not by listening.
- Touch gestures were exercised through synthetic camera/tap calls in headless tests, not on
  a capacitive touchscreen.

## Known non-features

Local multiplayer and online matchmaking are intentionally absent and are not advertised in
the UI. See the README limitations section.
