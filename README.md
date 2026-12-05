# Crescent Command

An original, commercially presented lunar real-time strategy game for Android. Expand a
network of outposts across hostile terrain, pipeline flux and ore through connected relays,
and destroy rival command cores before yours falls.

- **Engine:** Godot 4.3+ (release APK built with Godot 4.7.2 and its Android export templates)
- **Package:** `com.seleneworkshop.crescentcommand`
- **Version:** 1.1.0 (versionCode 2)
- **Release APK:** [`builds/release/CrescentCommand.apk`](builds/release/CrescentCommand.apk)
- **Orientation:** landscape, immersive
- **Minimum Android:** API 24 (Android 7.0)

## What is implemented

- 12-operation single-player campaign with briefing, tutorial steps, unlocks and rewards.
- Skirmish, Custom Game, Sandbox and guided Tutorial modes. 2–4 competitors per map.
- 22 hand-configured maps across 8 environments (lunar plain, crater field, highlands,
  asteroid, frozen moon, volcanic, industrial, contested), 14×10 to 26×18 hexes.
- 24 structures across 12 categories: command, energy, extraction, relays, defenses,
  artillery, missiles, radar, repair, research, comms and tactical specials.
- 14 weapons: direct fire, artillery, guided, area effect, interception, electronic
  warfare, reconnaissance and late-game strategic ordnance.
- Ballistic construction pods with flight time, interception and landing effects.
- Connected energy network (HQ-anchored BFS), flux/ore economy, brownout efficiency,
  shields, repair drones, research, upgrade levels and recycling.
- Fog of war, line-of-sight blocking terrain, minimap, selective visibility rules.
- Three objective types: annihilation, domination (hold ore nodes) and survival.
- Six distinct AI personalities with weighted decision-making, expansion, economy
  management, defense and tactical targeting. Four difficulty profiles change decision
  speed and accuracy/efficiency — never grant free resources.
- Touch-first interface: drag to pan, pinch to zoom, tap to select/launch/fire, minimap
  jump, contextual upgrade/recycle actions. Mouse and wheel supported for desktop.
- Original procedural artwork (47 PNGs), original synthesized music and SFX (17 WAVs),
  separate music/effects/interface volume buses.
- Persistent settings, progression, achievements, three save slots and load interface.
- In-app update checker against GitHub Releases with direct APK download/install on Android
  (always signed with the same permanent release key).

## Controls

| Action | Touch | Desktop |
| --- | --- | --- |
| Pan camera | drag one finger | right/middle drag |
| Zoom | pinch | mouse wheel |
| Inspect / select | tap hex | left click |
| Deploy structure | choose in bottom bar, tap highlighted hex | same |
| Fire weapon | select launcher, choose weapon, tap target | same |
| Minimap jump | tap minimap | click minimap |
| Pause | `| |` top-right | same |

 Structures must be placed within range of a connected building. Relays extend the
 network; a broken chain unpowers everything beyond it.

## Running from source

```bash
# With Godot 4.3+ on the PATH:
godot --headless --path game res://tests/TestScene.tscn   # 51 automated checks
godot --path game                                        # play in a window
```

See [docs/TESTING.md](docs/TESTING.md) for the full test report.

## Building an APK

```bash
./build-release.sh
```

The script requires `GODOT_BIN` (or `godot` on PATH), `ANDROID_HOME`, Godot Android
export templates, and the permanent release keystore. It refuses to build if the key or
its recorded fingerprint is missing, and verifies the produced APK signature before
success. Full setup and versioning details: [docs/BUILD_ANDROID.md](docs/BUILD_ANDROID.md).

## Repository layout

```
game/            Godot project (project.godot, scripts, scenes, data, maps, assets)
tools/           deterministic generators and content validators
android/         export preset template, version file
builds/release/  signed release APK
docs/            development, content, build, signing, testing documentation
(none)           signing material deliberately lives outside the repo
```

Signing material is intentionally **outside** the repository; see
[docs/SIGNING.md](docs/SIGNING.md).

## Known limitations

- Local multiplayer and online matchmaking are **not implemented**; they are not shown as
  playable menu options. The simulation supports multiple AI or human-flagged seats, but
  the in-game HUD binds controls to a single local commander.
- In-app install needs the one-time "Install unknown apps" consent on Android 8+; the APK
  must be signed with the same key as the installed app (guaranteed by this project).
- Installation/launch on a physical device or emulator was **not performed** in the build
  environment (no emulator image or device, and the installed `adb` binary does not match
  the host architecture). APK packaging, manifest, assets and signature were verified.
- Audio was validated numerically (format, duration, non-silence), not by listening.
- The mini-map is intentionally tactical rather than a full scrolling radar.

## Licensing

All game code, art, audio, maps and narrative content in this repository were created
originally for this project and are licensed under **GPL-3.0-only**. See
[ASSET_LICENSES.md](ASSET_LICENSES.md) and [LICENSE.md](LICENSE.md). Godot itself is a
separate project distributed under the MIT license.
