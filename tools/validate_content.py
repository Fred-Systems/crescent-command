import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA_DIR = os.path.join(ROOT, "game", "data")
MAP_DIR = os.path.join(ROOT, "game", "maps")

MAP_IDS = {
    "cradle_basin", "shackleton_rim", "copernicus_spur", "tail_of_hygebra",
    "red_sands", "vesta_forge", "glacier_run", "europa_shelf", "ember_fields",
    "kilauea_vent", "foundry_row", "orbital_dock", "iron_vein", "triple_point",
    "silent_plain", "crater_labyrinth", "the_needle", "cinder_choke",
    "frostfire", "clash_of_crowns", "dark_side", "hades_gate",
}

BUILDING_IDS = {
    "hq", "command_relay", "solar_array", "fusion_core", "rtg_generator",
    "regolith_harvester", "helium_pump", "cable_node", "microwave_relay",
    "pulse_turret", "laser_battery", "point_defense", "shield_dome",
    "mortar_emplacement", "railgun", "siege_launcher", "missile_silo",
    "radar_array", "repair_bay", "research_lab", "emp_node", "decoy_beacon",
    "phase_spire", "jump_gate",
}

WEAPON_IDS = {
    "pulse_bolt", "laser_lance", "mortar_shell", "plasma_mortar",
    "seeker_missile", "cruise_missile", "cluster_bomb", "ion_burst",
    "emp_pulse", "jammer_drone", "spy_probe", "phase_lance", "nova_warhead",
    "flak_burst",
}

PERSONALITY_IDS = {"bastion", "vanguard", "ballistic", "quartermaster", "jackal", "architect"}
DIFFICULTY_IDS = {"cadet", "veteran", "ace", "nightmare"}
DIFFICULTY_RANK = {"cadet": 0, "veteran": 1, "ace": 2, "nightmare": 3}
WEIGHT_KEYS = {"expand", "economy", "defense", "attack", "research"}
OBJECTIVE_TYPES = {"destroy_hq", "domination", "survival"}

errors = []


def fail(message):
    errors.append(message)


def is_number(value):
    return isinstance(value, (int, float)) and not isinstance(value, bool)


def is_int(value):
    return isinstance(value, int) and not isinstance(value, bool)


def in_range(value, low, high):
    return is_number(value) and low <= value <= high


def parse(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return json.load(handle)
    except FileNotFoundError:
        fail("missing file: " + path)
    except (OSError, ValueError) as exc:
        fail("cannot read " + path + ": " + str(exc))
    return None


def exact_keys(item, keys, where):
    if not isinstance(item, dict):
        fail(where + " must be an object")
        return False
    actual = set(item)
    if actual != keys:
        fail(where + " keys must be " + ", ".join(sorted(keys)) + "; got " + ", ".join(sorted(actual)))
        return False
    return True


def non_empty_text(item, key, where):
    value = item.get(key)
    if not isinstance(value, str) or not value.strip():
        fail(where + "." + key + " must be a non-empty string")


def id_list(item, key, allowed, where):
    values = item.get(key)
    if not isinstance(values, list) or not values:
        fail(where + "." + key + " must be a non-empty array")
        return
    for value in values:
        if value not in allowed:
            fail(where + "." + key + " has unknown id: " + str(value))


def external_ids(filename, fallback):
    path = os.path.join(DATA_DIR, filename)
    data = parse(path) if os.path.exists(path) else None
    if data is None:
        return set(fallback)
    if not isinstance(data, dict):
        fail(filename + " must be an object")
        return set(fallback)
    found = set()
    for key in ("buildings", "weapons"):
        if isinstance(data.get(key), list):
            for item in data[key]:
                if isinstance(item, dict) and isinstance(item.get("id"), str):
                    found.add(item["id"])
    if not found:
        return set(fallback)
    return set(fallback) | found


def map_ids():
    ids = set()
    if os.path.isdir(MAP_DIR):
        for filename in os.listdir(MAP_DIR):
            if not filename.endswith(".json"):
                continue
            data = parse(os.path.join(MAP_DIR, filename))
            if isinstance(data, dict) and isinstance(data.get("id"), str):
                ids.add(data["id"])
            else:
                ids.add(filename[:-5])
    return ids if ids else set(MAP_IDS)


def validate_personalities(known_buildings, known_weapons):
    data = parse(os.path.join(DATA_DIR, "ai_personalities.json"))
    if data is None:
        return
    if not exact_keys(data, {"version", "personalities"}, "personalities file"):
        return
    if data["version"] != 1:
        fail("personalities.version must be 1")
    entries = data["personalities"]
    if not isinstance(entries, list) or len(entries) != 6:
        fail("must have exactly 6 personalities")
        return
    ids = [entry.get("id") for entry in entries if isinstance(entry, dict)]
    if set(ids) != PERSONALITY_IDS or len(ids) != len(set(ids)):
        fail("personality ids must be exactly " + ", ".join(sorted(PERSONALITY_IDS)))
    required = {
        "id", "name", "description", "weights", "preferred_buildings",
        "preferred_weapons", "reaction_delay", "risk_tolerance", "color", "taunts",
    }
    tendencies = set()
    weight_sets = set()
    for entry in entries:
        if not isinstance(entry, dict):
            fail("personality entry must be an object")
            continue
        where = "personality " + str(entry.get("id"))
        if not exact_keys(entry, required, where):
            continue
        non_empty_text(entry, "name", where)
        non_empty_text(entry, "description", where)
        weights = entry["weights"]
        if isinstance(weights, dict) and set(weights) == WEIGHT_KEYS:
            for key, value in weights.items():
                if not in_range(value, 0.1, 2.0):
                    fail(where + ".weights." + key + " must be in 0.1..2.0")
            tendencies.add(max(weights, key=weights.get))
            weight_sets.add(tuple(sorted(weights.items())))
        else:
            fail(where + ".weights must have exactly " + ", ".join(sorted(WEIGHT_KEYS)))
        id_list(entry, "preferred_buildings", known_buildings, where)
        id_list(entry, "preferred_weapons", known_weapons, where)
        if not in_range(entry["reaction_delay"], 0.3, 2.5):
            fail(where + ".reaction_delay must be in 0.3..2.5")
        if not in_range(entry["risk_tolerance"], 0.0, 1.0):
            fail(where + ".risk_tolerance must be in 0.0..1.0")
        if not isinstance(entry["color"], str) or not re.fullmatch(r"#[0-9a-fA-F]{6}", entry["color"]):
            fail(where + ".color must be a #RRGGBB string")
        taunts = entry["taunts"]
        if not isinstance(taunts, list) or len(taunts) < 2 or not all(isinstance(t, str) and t.strip() for t in taunts):
            fail(where + ".taunts must have at least two non-empty lines")
    if len(weight_sets) != len(entries):
        fail("all personalities must have distinct weight profiles")
    if len(tendencies) < 4:
        fail("personalities must cover at least four distinct dominant tendencies")


def validate_difficulties():
    data = parse(os.path.join(DATA_DIR, "difficulties.json"))
    if data is None:
        return
    if not exact_keys(data, {"version", "difficulties"}, "difficulties file"):
        return
    if data["version"] != 1:
        fail("difficulties.version must be 1")
    entries = data["difficulties"]
    if not isinstance(entries, list) or len(entries) != 4:
        fail("must have exactly 4 difficulties")
        return
    ids = [entry.get("id") for entry in entries if isinstance(entry, dict)]
    if set(ids) != DIFFICULTY_IDS or len(ids) != len(set(ids)):
        fail("difficulty ids must be exactly " + ", ".join(sorted(DIFFICULTY_IDS)))
    required = {
        "id", "name", "decision_interval", "accuracy_modifier",
        "economy_efficiency", "aggression_modifier", "description",
    }
    for entry in entries:
        if not isinstance(entry, dict):
            fail("difficulty entry must be an object")
            continue
        where = "difficulty " + str(entry.get("id"))
        if set(entry) != required:
            fail(where + " must have only the schema keys; bonus resources are not allowed")
            continue
        non_empty_text(entry, "name", where)
        non_empty_text(entry, "description", where)
        ranges = {
            "decision_interval": (0.6, 4.0),
            "accuracy_modifier": (0.75, 1.05),
            "economy_efficiency": (0.8, 1.0),
            "aggression_modifier": (0.6, 1.4),
        }
        for key, (low, high) in ranges.items():
            if not in_range(entry[key], low, high):
                fail(where + "." + key + " must be in " + str(low) + ".." + str(high))


def validate_campaign(known_maps, known_personalities, known_difficulties, known_unlocks):
    data = parse(os.path.join(DATA_DIR, "campaign.json"))
    if data is None:
        return
    if not exact_keys(data, {"version", "levels"}, "campaign file"):
        return
    if data["version"] != 1:
        fail("campaign.version must be 1")
    levels = data["levels"]
    if not isinstance(levels, list) or len(levels) != 12:
        fail("must have exactly 12 campaign levels")
        return
    expected_ids = ["c" + str(n).zfill(2) for n in range(1, 13)]
    actual_ids = [level.get("id") for level in levels if isinstance(level, dict)]
    if actual_ids != expected_ids:
        fail("campaign ids must be c01..c12 in ascending order")
    required = {"id", "name", "map", "briefing", "objectives", "enemies", "reward", "hint", "tutorial_steps"}
    ranks = []
    previous_flux = -1
    previous_ore = -1
    used_types = set()
    for index, level in enumerate(levels):
        if not isinstance(level, dict):
            fail("campaign level must be an object")
            continue
        where = "level " + str(level.get("id"))
        if not exact_keys(level, required, where):
            continue
        non_empty_text(level, "name", where)
        non_empty_text(level, "briefing", where)
        non_empty_text(level, "hint", where)
        if level["map"] not in known_maps:
            fail(where + " references unknown map: " + str(level["map"]))
        objectives = level["objectives"]
        if not isinstance(objectives, list) or not objectives:
            fail(where + ".objectives must be a non-empty array")
        else:
            for objective in objectives:
                if not exact_keys(objective, {"type", "target", "description"}, where + ".objective"):
                    continue
                if objective["type"] not in OBJECTIVE_TYPES:
                    fail(where + " has unknown objective type: " + str(objective["type"]))
                used_types.add(objective["type"])
                if not is_int(objective["target"]) or objective["target"] < 1:
                    fail(where + ".objective.target must be a positive integer")
                if not isinstance(objective["description"], str) or not objective["description"].strip():
                    fail(where + ".objective.description must be a non-empty string")
        enemies = level["enemies"]
        if not isinstance(enemies, list) or not 1 <= len(enemies) <= 3:
            fail(where + ".enemies must have 1 to 3 entries")
        else:
            for enemy in enemies:
                if not exact_keys(enemy, {"personality", "difficulty"}, where + ".enemy"):
                    continue
                if enemy["personality"] not in known_personalities:
                    fail(where + " references unknown personality: " + str(enemy["personality"]))
                if enemy["difficulty"] not in known_difficulties:
                    fail(where + " references unknown difficulty: " + str(enemy["difficulty"]))
            ranks.append(max(DIFFICULTY_RANK[e["difficulty"]] for e in enemies if isinstance(e, dict) and e.get("difficulty") in DIFFICULTY_RANK))
        reward = level["reward"]
        if not exact_keys(reward, {"flux", "ore", "unlock"}, where + ".reward"):
            continue
        for key in ("flux", "ore"):
            if not is_int(reward[key]) or reward[key] < 0:
                fail(where + ".reward." + key + " must be a non-negative integer")
        if reward["unlock"] != "" and reward["unlock"] not in known_unlocks:
            fail(where + " references unknown unlock: " + str(reward["unlock"]))
        steps = level["tutorial_steps"]
        if not isinstance(steps, list) or not all(isinstance(step, str) and step.strip() for step in steps):
            fail(where + ".tutorial_steps must be an array of non-empty strings")
        elif index == 0 and len(steps) < 3:
            fail("c01 must have at least 3 tutorial_steps")
        if reward.get("flux", -1) < previous_flux or reward.get("ore", -1) < previous_ore:
            fail(where + " rewards must not decrease")
        previous_flux = reward.get("flux", previous_flux)
        previous_ore = reward.get("ore", previous_ore)
    if ranks != sorted(ranks):
        fail("campaign difficulties must not decrease: " + str(ranks))
    if ranks and ranks[0] >= ranks[-1]:
        fail("campaign difficulty must increase overall")
    if used_types != OBJECTIVE_TYPES:
        fail("campaign must use destroy_hq, domination and survival objectives")
    if len(levels) == 12 and len(levels[7]["enemies"] if isinstance(levels[7], dict) else []) < 2:
        fail("later campaign levels must field multiple opponents")


def main():
    buildings = external_ids("buildings.json", BUILDING_IDS)
    weapons = external_ids("weapons.json", WEAPON_IDS)
    personalities_file = parse(os.path.join(DATA_DIR, "ai_personalities.json"))
    difficulties_file = parse(os.path.join(DATA_DIR, "difficulties.json"))
    known_personalities = set(PERSONALITY_IDS)
    known_difficulties = set(DIFFICULTY_IDS)
    if isinstance(personalities_file, dict) and isinstance(personalities_file.get("personalities"), list):
        known_personalities |= {
            entry.get("id") for entry in personalities_file["personalities"]
            if isinstance(entry, dict) and isinstance(entry.get("id"), str)
        }
    if isinstance(difficulties_file, dict) and isinstance(difficulties_file.get("difficulties"), list):
        known_difficulties |= {
            entry.get("id") for entry in difficulties_file["difficulties"]
            if isinstance(entry, dict) and isinstance(entry.get("id"), str)
        }
    validate_personalities(buildings, weapons)
    validate_difficulties()
    validate_campaign(map_ids(), known_personalities, known_difficulties, buildings | weapons)
    if errors:
        print("VALIDATION FAILED (" + str(len(errors)) + " issues)")
        for error in errors:
            print(" - " + error)
        return 1
    print("VALIDATION PASSED")
    print("personalities: 6 | difficulties: 4 | campaign levels: 12 | maps referenced: valid")
    return 0


if __name__ == "__main__":
    sys.exit(main())
