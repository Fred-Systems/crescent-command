# Content Reference

## Maps (22)

| ID | Name | Environment | Size | Starts | Objective |
| --- | --- | --- | --- | --- | --- |
| cradle_basin | Cradle Basin | lunar_plain | 18×12 | 2 | annihilation |
| shackleton_rim | Shackleton Rim | crater_field | 20×13 | 2 | annihilation |
| copernicus_spur | Copernicus Spur | highlands | 22×14 | 2 | domination |
| tail_of_hygebra | Tail of Hygebra | lunar_plain | 24×16 | 3 | annihilation |
| red_sands | Red Sands | asteroid | 20×14 | 2 | annihilation |
| vesta_forge | Vesta Forge | industrial | 22×14 | 2 | domination |
| glacier_run | Glacier Run | frozen_moon | 24×15 | 2 | annihilation |
| europa_shelf | Europa Shelf | frozen_moon | 20×12 | 3 | annihilation |
| ember_fields | Ember Fields | volcanic | 22×16 | 3 | domination |
| kilauea_vent | Kilauea Vent | volcanic | 18×14 | 2 | annihilation |
| foundry_row | Foundry Row | industrial | 24×14 | 2 | domination |
| orbital_dock | Orbital Dock | contested | 26×18 | 4 | domination |
| iron_vein | Iron Vein | highlands | 20×16 | 2 | domination |
| triple_point | Triple Point | contested | 24×16 | 3 | domination |
| silent_plain | Silent Plain | lunar_plain | 14×10 | 2 | survival |
| crater_labyrinth | Crater Labyrinth | crater_field | 22×16 | 2 | annihilation |
| the_needle | The Needle | highlands | 18×16 | 2 | annihilation |
| cinder_choke | Cinder Choke | volcanic | 20×12 | 2 | survival |
| frostfire | Frostfire | contested | 22×14 | 2 | domination |
| clash_of_crowns | Clash of Crowns | contested | 26×16 | 4 | domination |
| dark_side | Dark Side | lunar_plain | 24×18 | 2 | survival |
| hades_gate | Hades Gate | volcanic | 26×18 | 4 | annihilation |

Every layout is unique; `tools/validate_maps.py` checks row widths, buildable starts,
ore reachability (hex radius 9), objective fields and layout hashes.

## Buildings (24)

| Category | Structures |
| --- | --- |
| Command | Command Core |
| Comms | Command Relay |
| Energy | Solar Array, Fusion Core, RTG Generator |
| Resource | Regolith Harvester, Helium Pump |
| Relay | Cable Node, Microwave Relay |
| Defense | Pulse Turret, Laser Battery, Point Defense, Shield Dome |
| Artillery | Mortar Emplacement, Railgun, Siege Launcher |
| Missiles | Missile Silo |
| Radar | Radar Array |
| Repair | Repair Bay |
| Research | Research Lab |
| Special | EMP Node, Decoy Beacon, Phase Spire, Jump Gate |

Each has build cost (ore/flux), energy draw, production, health, vision, link and build
ranges, three upgrade levels (two for basic relays/decoys), destruction behavior and a
unique procedurally generated 96×96 sprite.

## Weapons (14)

Pulse Bolt, Laser Lance, Mortar Shell, Plasma Mortar, Seeker Missile, Cruise Missile,
Cluster Bomb, Ion Burst, EMP Pulse, Jammer Drone, Spy Probe, Phase Lance, Nova Warhead,
Flak Burst.

Direct-fire weapons are accurate and cheap; artillery arcs over ridges but is interceptable;
guided missiles track but can be jammed; area weapons punish clusters; EW disables networks;
Phase Lance ignores shields; Nova Warhead is a costly strategic finisher; Flak Burst
intercepts enemy projectiles in flight.

## AI personalities (6)

| ID | Name | Tendency |
| --- | --- | --- |
| bastion | Warden Sol Marna | defensive builder, shielded turtling |
| vanguard | Spearhead Ivo Kade | fast expansion, direct fire |
| ballistic | Siege-Minder Orra Vale | artillery and long-range pressure |
| quartermaster | Quartermaster Dess Halloway | economy optimization |
| jackal | Jackal Nyx Rook | opportunistic aggression |
| architect | Architect-Eidolon Sera Voss | research and advanced tech |

Difficulty profiles: Cadet, Veteran, Ace, Nightmare. They modify decision interval,
accuracy, aggression and economic *efficiency* (≤ 1.0). They never grant extra resources.

## Campaign (12 operations)

First Light → Rim Vigil → Spur of Contention → Tail of Hygebra → Red Sands →
Forge Convergence → Glacier Run → Ember Fields → Foundry Row → Orbital Dock →
Clash of Crowns → Hades Gate.

Each operation supplies a briefing, hint, tutorial steps for early missions, objectives,
one to three opponents, and rewards (flux, ore, structure/weapon unlocks). Completion is
persisted in `user://progression.cfg`.
