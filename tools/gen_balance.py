import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "game" / "data"
OUT.mkdir(parents=True, exist_ok=True)

BUILDINGS = [
    ("hq", "Command Core", "command", "The heart of the outpost. Generates baseline flux, anchors the energy network and scores every victory condition.", 0, 0, 0, 4.0, 0, 460, 5, 6, 4, 3, 140, 90, 1.0, [], 1.0, 0, 0, 0, "command", 0, "#7fd4ff"),
    ("command_relay", "Command Relay", "comms", "Extends tactical control and broadcasts electronic warfare bursts across the network.", 70, 40, 1.5, 0, 0, 140, 4, 7, 5, 3, 60, 40, 6.0, ["jammer_drone"], 1.0, 0, 0, 0, "comms", 2, "#9b8cff"),
    ("solar_array", "Solar Array", "energy", "Cheap sunlight collection. Output is halved during eclipse events and on frozen moons.", 45, 10, 0, 3.2, 0, 110, 2, 4, 3, 3, 35, 20, 1.0, [], 1.0, 0, 0, 0, "solar", 0, "#ffd166"),
    ("fusion_core", "Fusion Core", "energy", "High-output reactor. Expensive, power-hungry to build and a tempting target for artillery.", 170, 90, 0, 9.0, 0, 200, 3, 4, 3, 3, 110, 70, 1.0, [], 1.0, 0, 0, 0, "fusion", 3, "#ff9f43"),
    ("rtg_generator", "RTG Generator", "energy", "Slow, steady and weatherproof isotope generator. Ideal for exposed forward outposts.", 60, 20, 0, 2.0, 0, 130, 2, 4, 3, 3, 45, 25, 1.0, [], 1.0, 0, 0, 0, "rtg", 0, "#8ce99a"),
    ("regolith_harvester", "Regolith Harvester", "resource", "Extracts ore from any tile; doubles output when sited directly on a deposit.", 55, 25, 0.5, 0, 0.9, 120, 3, 4, 3, 3, 40, 25, 1.0, [], 1.0, 0, 0, 0, "harvest", 0, "#d9a066"),
    ("helium_pump", "Helium Pump", "resource", "Condenses volatile fuel from regolith. Produces flux and a trickle of ore.", 85, 45, 0.8, 2.4, 0.4, 130, 3, 4, 3, 3, 60, 40, 1.0, [], 1.0, 0, 0, 0, "pump", 1, "#63e6be"),
    ("cable_node", "Cable Node", "relay", "Inexpensive network hop. Cheap enough to spam across a continent, fragile enough to matter.", 18, 6, 0.2, 0, 0, 80, 2, 6, 4, 2, 14, 8, 1.0, [], 1.0, 0, 0, 0, "relay", 0, "#74c0fc"),
    ("microwave_relay", "Microwave Relay", "relay", "Long-haul network backbone. One relay can bridge a whole crater field.", 55, 30, 1.0, 0, 0, 100, 3, 10, 6, 3, 40, 25, 1.0, [], 1.0, 0, 0, 0, "relay", 1, "#4dabf7"),
    ("pulse_turret", "Pulse Turret", "defense", "Reliable direct-fire defense. Cheap, quick-firing and effective against unshielded pods.", 65, 30, 1.5, 0, 0, 160, 5, 4, 4, 3, 50, 35, 1.1, ["pulse_bolt"], 1.0, 0, 0, 0, "defense", 0, "#ff6b6b"),
    ("laser_battery", "Laser Battery", "defense", "Precision beam array with long reach and near-instant time on target.", 120, 70, 3.0, 0, 0, 170, 6, 4, 4, 3, 80, 55, 1.4, ["laser_lance"], 1.15, 0, 0, 0, "defense", 2, "#ff8787"),
    ("point_defense", "Point Defense", "defense", "Automated flak screen that intercepts incoming missiles and shells in flight.", 75, 40, 2.0, 0, 0, 150, 5, 4, 4, 3, 55, 38, 0.5, ["flak_burst"], 0.8, 0, 0, 0, "defense", 1, "#ffa8a8"),
    ("shield_dome", "Shield Dome", "defense", "Projects an absorbing barrier over nearby structures. Regenerates when power is stable.", 150, 110, 5.0, 0, 0, 220, 4, 4, 3, 3, 100, 75, 1.0, [], 1.0, 190, 0, 0, "shield", 3, "#66d9e8"),
    ("mortar_emplacement", "Mortar Emplacement", "artillery", "Lobbed shells over ridges. Slow flight gives defenders time to react.", 95, 60, 2.0, 0, 0, 140, 6, 4, 5, 3, 65, 45, 3.2, ["mortar_shell"], 1.0, 0, 0, 0, "artillery", 1, "#e599f7"),
    ("railgun", "Railgun", "artillery", "Long-range kinetic lance that punches through armor and shields alike.", 180, 110, 4.5, 0, 0, 190, 7, 4, 6, 3, 120, 85, 2.4, ["laser_lance"], 1.6, 0, 0, 0, "artillery", 3, "#b197fc"),
    ("siege_launcher", "Siege Launcher", "artillery", "Heavy platform for plasma and cluster ordnance. Devastating, slow and power-hungry.", 220, 140, 5.0, 0, 0, 200, 6, 4, 5, 3, 150, 110, 4.5, ["plasma_mortar", "cluster_bomb"], 1.0, 0, 0, 0, "artillery", 3, "#da77f2"),
    ("missile_silo", "Missile Silo", "missiles", "Vertical launch complex. Swap warheads to match the target, from seekers to strategic novas.", 200, 130, 3.5, 0, 0, 210, 5, 4, 4, 3, 140, 100, 2.0, ["seeker_missile", "cruise_missile", "nova_warhead"], 1.0, 0, 0, 0, "missiles", 3, "#f06595"),
    ("radar_array", "Radar Array", "radar", "Peers over ridges and reveals enemy structures across a wide radius.", 85, 45, 2.5, 0, 0, 130, 9, 4, 4, 3, 60, 40, 3.0, ["spy_probe"], 1.0, 0, 0, 0, "radar", 1, "#91a7ff"),
    ("repair_bay", "Repair Bay", "repair", "Robotic service drones restore adjacent structures under fire.", 90, 50, 2.0, 0, 0, 170, 4, 4, 3, 3, 65, 45, 1.0, [], 1.0, 0, 5.0, 0, "repair", 2, "#a9e34b"),
    ("research_lab", "Research Lab", "research", "Turns surplus flux into research data, accelerating global upgrade discounts.", 130, 90, 3.5, 0, 0, 150, 4, 4, 3, 3, 95, 70, 1.0, [], 1.0, 0, 0, 1.0, "research", 2, "#5c7cfa"),
    ("emp_node", "EMP Node", "special", "Broadcasts a disruption pulse that disables enemy networks and defenses briefly.", 140, 100, 4.0, 0, 0, 150, 5, 4, 4, 3, 100, 75, 7.0, ["emp_pulse"], 1.0, 0, 0, 0, "special", 3, "#22b8cf"),
    ("decoy_beacon", "Decoy Beacon", "special", "Projects false network signatures, jamming enemy targeting and drawing fire.", 45, 25, 0.8, 0, 0, 90, 3, 4, 3, 2, 30, 20, 5.0, ["jammer_drone"], 1.0, 0, 0, 0, "special", 2, "#aac8ff"),
    ("phase_spire", "Phase Spire", "special", "Experimental lance that bypasses shields and tears open armored cores.", 240, 180, 6.0, 0, 0, 190, 6, 4, 5, 3, 170, 130, 5.5, ["phase_lance", "ion_burst"], 1.0, 0, 0, 0, "special", 4, "#e599f7"),
    ("jump_gate", "Jump Gate", "special", "Advanced logistics hub. Halves pod launch time and enables ion strike delivery.", 260, 200, 6.5, 0, 0, 240, 6, 5, 5, 3, 190, 145, 6.0, ["ion_burst"], 1.0, 0, 0, 0, "special", 5, "#845ef7"),
]

BKEYS = ["id", "name", "category", "desc", "cost_ore", "cost_flux", "energy", "prod_flux", "prod_ore", "health", "vision", "link_range", "build_range", "max_level", "upgrade_ore", "upgrade_flux", "cooldown", "weapons", "damage_mult", "shield_hp", "repair_rate", "research_rate", "special", "unlock", "color"]
buildings = [dict(zip(BKEYS, row)) for row in BUILDINGS]
(OUT / "buildings.json").write_text(json.dumps({"version": 1, "buildings": buildings}, indent=2, ensure_ascii=False) + "\n")

WEAPONS = [
    ("pulse_bolt", "Pulse Bolt", "direct", "Fast, accurate kinetic bolt. The backbone of every early defense.", 34, 0, 1, 5, 0.35, 1.1, 8, 0, 0.96, True, 0.2, 0.0, "#ff8787", 0, ""),
    ("laser_lance", "Laser Lance", "direct", "Focused beam with excellent reach; inefficient against hardened shields.", 58, 0, 2, 7, 0.15, 1.5, 16, 2, 0.99, True, 0.35, 0.0, "#ff6b6b", 2, ""),
    ("mortar_shell", "Mortar Shell", "artillery", "Arcing shell that clears ridges. Long flight time invites interception.", 72, 1, 2, 9, 1.6, 3.2, 14, 4, 0.86, True, 0.1, 0.0, "#e599f7", 1, ""),
    ("plasma_mortar", "Plasma Mortar", "artillery", "Superheated payload leaving a lingering burn on impact.", 115, 1, 2, 8, 1.9, 4.5, 28, 9, 0.88, True, 0.5, 0.0, "#f783ac", 3, "burn"),
    ("seeker_missile", "Seeker Missile", "guided", "Guided warhead that tracks its target but can be decoyed or shot down.", 96, 0, 2, 12, 1.8, 2.5, 22, 6, 0.94, True, 0.15, 0.0, "#f06595", 3, "track"),
    ("cruise_missile", "Cruise Missile", "guided", "Long, flat trajectory and heavy payload. Slow to reload but hard to stop.", 138, 0, 3, 16, 2.6, 7.0, 42, 14, 0.97, True, 0.2, 0.0, "#fa5252", 3, "track"),
    ("cluster_bomb", "Cluster Bomb", "aoe", "Splits into submunitions over a wide area. Cruel against clustered infrastructure.", 26, 2, 2, 10, 2.0, 5.0, 30, 10, 0.82, True, 0.1, 0.0, "#cc5de8", 3, "cluster"),
    ("ion_burst", "Ion Burst", "aoe", "Charged atmospheric burst that overloads electronics over a broad radius.", 88, 2, 1, 11, 1.2, 6.0, 46, 16, 0.9, False, 0.9, 2.5, "#748ffc", 4, "ion"),
    ("emp_pulse", "EMP Pulse", "ew", "Non-lethal disruption wave. Disables defenses and relays without destroying them.", 18, 2, 1, 7, 0.9, 7.0, 34, 10, 1.0, False, 1.5, 4.5, "#22b8cf", 3, "emp"),
    ("jammer_drone", "Jammer Drone", "ew", "Drifts into enemy airspace and degrades the accuracy of nearby defenses.", 8, 1, 1, 9, 1.4, 6.0, 18, 5, 1.0, True, 0.0, 2.0, "#9b8cff", 2, "jam"),
    ("spy_probe", "Spy Probe", "support", "Reconnaissance flight that permanently reveals a patch of hostile territory.", 0, 0, 1, 14, 2.2, 8.0, 20, 6, 1.0, True, 0.0, 0.0, "#91a7ff", 1, "scan"),
    ("phase_lance", "Phase Lance", "strategic", "Phase-shifted beam that ignores shields entirely and pierces armor.", 165, 0, 2, 10, 0.5, 8.0, 70, 24, 0.98, False, 0.0, 0.0, "#e599f7", 4, "pierce"),
    ("nova_warhead", "Nova Warhead", "strategic", "Late-game strategic warhead. Enormous area damage, devastating price and cooldown.", 310, 4, 3, 18, 3.5, 22.0, 160, 60, 0.95, True, 1.0, 1.0, "#ffd43b", 5, "nova"),
    ("flak_burst", "Flak Burst", "defense", "Interceptor round tuned to destroy incoming projectiles mid-flight.", 26, 1, 1, 6, 0.3, 0.5, 7, 1, 0.8, False, 0.0, 0.0, "#ffa8a8", 1, "intercept"),
]
WKEYS = ["id", "name", "category", "desc", "damage", "aoe", "range_min", "range_max", "travel", "cooldown", "cost_flux", "cost_ore", "accuracy", "interceptable", "shield_damage", "emp", "color", "unlock", "special"]
weapons = [dict(zip(WKEYS, row)) for row in WEAPONS]
(OUT / "weapons.json").write_text(json.dumps({"version": 1, "weapons": weapons}, indent=2, ensure_ascii=False) + "\n")

print(f"wrote {len(buildings)} buildings and {len(weapons)} weapons")
