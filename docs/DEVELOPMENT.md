# Development Guide

## Architecture

Godot 4.x, GDScript, no external runtime dependencies. `game/project.godot` declares five
autoloads: `Events` (signal bus), `ContentDB` (JSON data/maps), `SettingsManager`,
`Progression`, `AudioManager` and `UpdateManager`.

| Layer | Files | Responsibility |
| --- | --- | --- |
| Core | `scripts/core/CC.gd`, `ContentDB.gd`, `SaveSystem.gd`, `SettingsManager.gd`, `Events.gd` | hex math, data loading, persistence, settings, signals |
| Simulation | `scripts/game/HexMap.gd`, `GameWorld.gd`, `PlayerState.gd`, `BuildingState.gd`, `ProjectileState.gd` | economy, network, pods, weapons, fog, objectives, serialization |
| Rendering/input | `scripts/game/MapView.gd` | hex rendering, glow/network links, particles, touch/mouse camera |
| AI | `scripts/ai/AIController.gd` | weighted decision-making per personality/difficulty |
| UI | `scripts/ui/*.gd` | all menus, HUD, minimap, overlays built in code with a shared factory |
| Updates | `scripts/systems/UpdateManager.gd` | GitHub Releases check, APK download, Android install intent via AndroidRuntime/JavaClassWrapper |
| Orchestration | `scripts/main.gd` | screen lifecycle, match start, save/load, results |

No scene files are needed for individual entities: UI and entities are constructed in GDScript.
`scenes/Main.tscn` is the only authored scene, plus the headless test scene.

## Data-driven content

- `game/data/buildings.json` — 24 structures. Fields: costs, energy draw/production,
  health, vision, link/build range, upgrade costs, arsenal, shield/repair/research values.
- `game/data/weapons.json` — 14 weapons. Fields: damage, AoE, range, travel, cooldown,
  cost, accuracy, shield damage, EMP duration, special behavior.
- `game/data/ai_personalities.json` — six weighted AI profiles.
- `game/data/difficulties.json` — four profiles. `economy_efficiency` is always ≤ 1.0.
- `game/data/campaign.json` — 12 operations referencing maps, enemies, objectives, rewards.
- `game/maps/*.json` — 22 maps. `terrain` rows use `P O C R I L F X`.

### Regenerating generated content

```bash
python3 tools/gen_balance.py       # buildings.json + weapons.json
python3 tools/gen_maps.py          # 22 maps
python3 tools/gen_art.py           # all PNGs (Pillow)
python3 tools/gen_audio.py         # all WAVs (stdlib synthesis)
python3 tools/gen_launcher_icons.py
python3 tools/validate_maps.py
python3 tools/validate_art.py
python3 tools/validate_audio.py
python3 tools/validate_content.py
```

`gen_maps.py` is deterministic; map layouts are unique by SHA-style hash and validated for
buildable starts, ore reachability and unique layouts. Re-running it does not change output.

## Adding content

1. **Building:** add a row to `BUILDINGS` in `tools/gen_balance.py`, regenerate, then add
   a 96×96 sprite named `<id>.png` via `tools/gen_art.py`. Give it a distinct cost, role,
   energy value and at least one meaningful mechanic.
2. **Weapon:** add a row to `WEAPONS`, regenerate, add `proj_<kind>.png`, and give at least
   one building the weapon in its `weapons` array.
3. **Map:** add an entry to `gen_maps.py` with a new seed and a distinct terrain motif,
   regenerate and validate. Ensure every start is buildable with nearby ore.
4. **AI personality:** add to `ai_personalities.json` with distinct weights; the controller
   reads all fields generically.
5. **Campaign mission:** add to `campaign.json` with a valid map/personality/difficulty and
   reward unlocks.

## Economy model

Every 0.25 s each alive player gains `Σ(prod_flux) - Σ(energy)` flux and `Σ(prod_ore)` ore,
scaled by difficulty efficiency and a 0.45 brownout multiplier when the network is in
deficit. Harvesters on `O` tiles produce double. Only buildings linked to the Command Core
through relay ranges operate. Shields regenerate with stable power; repair bays heal nearby
structures; research labs accumulate research points.

## Projectile model

Pods and weapons are `ProjectileState` instances with timed arcs. Interceptors check enemy
point-defense each frame; impacts resolve accuracy, falloff, shield multipliers, EMP,
burn, jamming, scanning and special warheads. All outcomes are deterministic enough for
headless assertions while remaining varied in play.

## Performance notes

- Hex culling restricts drawing to visible tiles.
- Sprites are imported as compressed canvas textures; no per-frame allocations for art.
- Simulation runs at variable frame delta with a fixed 0.25 s economy tick.
- `gl_compatibility` renderer keeps mid-range Android devices supported.
- Art totals ~1.8 MB and audio ~4 MB before compression.
