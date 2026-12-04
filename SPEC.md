# Crescent Command — Content & Interface Specification (v1)

All content files live under `game/`. JSON is UTF-8, 2-space indent, no comments.

## Hex grid convention
- Offset ("odd-r") hex grid, flat-top hexes. `q` is column 0..w-1, `r` is row 0..h-1.
- Terrain is an array of strings, one per row, each exactly `w` characters.
- Terrain legend: `P`=plain, `O`=ore deposit, `C`=crater (blocked, blocks line of sight),
  `R`=ridge (blocked, blocks LOS), `I`=ice (buildable), `L`=lava (blocked),
  `F`=industrial floor (buildable), `X`=ruins (buildable, ore bonus).
- `starts` entries must point at buildable tiles (`P`,`O`,`I`,`F`,`X`).

## Map file: `game/maps/<id>.json`
```json
{
  "id": "cradle_basin",
  "name": "Cradle Basin",
  "environment": "lunar_plain",
  "description": "one sentence",
  "size": [18, 12],
  "difficulty": 1,
  "seed": 101,
  "terrain": ["PPPP...", "..."],
  "starts": [{"q": 2, "r": 6}, {"q": 15, "r": 5}],
  "objective": {"type": "annihilation", "value": 1, "target": 0},
  "unlock": 0,
  "tags": ["intro", "symmetrical"]
}
```
`objective.type`: `annihilation` (destroy all enemy HQs), `domination` (control `value` ore nodes for `target` seconds), `survival` (survive `value` seconds).

Required map IDs (exactly 22 files):
cradle_basin, shackleton_rim, copernicus_spur, tail_of_hygebra, red_sands,
vesta_forge, glacier_run, europa_shelf, ember_fields, kilauea_vent, foundry_row,
orbital_dock, iron_vein, triple_point, silent_plain, crater_labyrinth, the_needle,
cinder_choke, frostfire, clash_of_crowns, dark_side, hades_gate.

Each map MUST have a genuinely different terrain layout (no copies with renamed headers).
Vary width/height (14x10 .. 26x18), start count (2, 3 or 4), terrain mix, chokepoints,
ore distribution and start symmetry/asymmetry. Environments:
lunar_plain, crater_field, highlands, asteroid, frozen_moon, volcanic, industrial, contested.

## Data files (written by the lead developer, read by all)
- `game/data/buildings.json` — 24 buildings. IDs:
  hq, command_relay, solar_array, fusion_core, rtg_generator, regolith_harvester,
  helium_pump, cable_node, microwave_relay, pulse_turret, laser_battery,
  point_defense, shield_dome, mortar_emplacement, railgun, siege_launcher,
  missile_silo, radar_array, repair_bay, research_lab, emp_node, decoy_beacon,
  phase_spire, jump_gate.
- `game/data/weapons.json` — 14 weapons. IDs:
  pulse_bolt, laser_lance, mortar_shell, plasma_mortar, seeker_missile,
  cruise_missile, cluster_bomb, ion_burst, emp_pulse, jammer_drone, spy_probe,
  phase_lance, nova_warhead, flak_burst.

## AI personality file: `game/data/ai_personalities.json`
```json
{
  "version": 1,
  "personalities": [
    {
      "id": "bastion", "name": "The Bastion", "description": "one sentence",
      "weights": {"expand":0.5,"economy":1.2,"defense":1.6,"attack":0.4,"research":0.8},
      "preferred_buildings": ["pulse_turret","shield_dome"],
      "preferred_weapons": ["pulse_bolt"],
      "reaction_delay": 1.2, "risk_tolerance": 0.3, "color": "#4fa3d1",
      "taunts": ["short line", "short line"]
    }
  ]
}
```
Exactly 6 personalities, ids: bastion, vanguard, ballistic, quartermaster, jackal, architect.
Weights are in 0.1..2.0. `reaction_delay` in seconds 0.3..2.5 (lower = sharper AI).
`risk_tolerance` 0.0..1.0.

## Difficulty file: `game/data/difficulties.json`
```json
{
  "version": 1,
  "difficulties": [
    {"id":"cadet","name":"Cadet","decision_interval":3.5,"accuracy_modifier":0.75,
     "economy_efficiency":0.8,"aggression_modifier":0.6,"description":"..."}
  ]
}
```
Exactly 4: cadet, veteran, ace, nightmare. IMPORTANT: difficulty changes decision speed,
decision quality and AI economic *efficiency* (<=1.0), NEVER bonus resources for AI.
`decision_interval` 0.6..4.0 seconds, `accuracy_modifier` 0.75..1.05,
`economy_efficiency` 0.8..1.0, `aggression_modifier` 0.6..1.4.

## Campaign file: `game/data/campaign.json`
```json
{
  "version": 1,
  "levels": [
    {
      "id":"c01","name":"First Light","map":"cradle_basin",
      "briefing":"two sentences",
      "objectives":[{"type":"destroy_hq","target":1,"description":"..."}],
      "enemies":[{"personality":"bastion","difficulty":"cadet"}],
      "reward":{"flux":100,"ore":120,"unlock":"fusion_core"},
      "hint":"one tutorial hint",
      "tutorial_steps":["hint 1","hint 2","hint 3"]
    }
  ]
}
```
12 levels, ids c01..c12, increasing difficulty, every `map` must be one of the 22 map IDs,
and every personality/difficulty/building/unlock id must exist in the other files.
Objective types: `destroy_hq`, `domination`, `survival`.
First level must have 3+ tutorial_steps; later levels may have empty arrays.

## Art assets (`tools/gen_art.py` generates them, Pillow only)
- `game/assets/art/terrain_<type>.png` for types: plain, ore, crater, ridge, ice, lava, industrial, ruins. Hex tile 96x84 px, transparent outside the hex, subtle bevel + texture.
- `game/assets/art/buildings/<building_id>.png` for all 24 building IDs — 96x96 px, top-down stylized, glowing accents, transparent background, distinct silhouette/palette per category.
- `game/assets/art/proj_<kind>.png` for kinds: bolt, shell, missile, plasma, emp, probe, nova, flak (64x64).
- `game/assets/art/pod.png` (64x64) — construction pod.
- `game/assets/art/logo.png` (1024x512) — original title logo with text "CRESCENT COMMAND", transparent.
- `game/assets/art/space_bg.png` (1024x1024) — dark starfield/nebula, tileable-ish.
- `game/assets/art/icon_flux.png`, `icon_ore.png`, `icon_shield.png`, `icon_radar.png` (64x64).

## Audio assets (`tools/gen_audio.py` generates them, Python stdlib only)
- Music (22.05 kHz, mono, 16-bit): `menu_theme.wav` (~24 s), `battle_theme.wav` (~32 s), `victory.wav` (~8 s), `defeat.wav` (~8 s), `ambience.wav` (~16 s).
- SFX: `ui_click`, `ui_hover`, `launch`, `build`, `explosion`, `hit`, `laser`, `missile`, `emp`, `shield`, `alert`, `resource` (.wav, <=1.5 s).
Write to `game/assets/audio/`. Generate everything from oscillators/noise envelopes — no external samples, no copyrighted material. Keep total under 12 MB.

## Godot integration contract
- Godot 4.3+ / GDScript. Project root is `game/`. Data loaded from `res://data/*.json`, maps from `res://maps/*.json`.
- Art loaded from `res://assets/art/...`, audio from `res://assets/audio/...`.
- Sprites are preloaded by id: building sprite path `res://assets/art/buildings/<id>.png`.
