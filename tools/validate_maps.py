import hashlib
import json
import os
import sys

BUILDABLE = set("POIFX")
TERRAIN_CHARS = set("POCRILFX")
REQUIRED_IDS = [
    "cradle_basin", "shackleton_rim", "copernicus_spur", "tail_of_hygebra",
    "red_sands", "vesta_forge", "glacier_run", "europa_shelf", "ember_fields",
    "kilauea_vent", "foundry_row", "orbital_dock", "iron_vein", "triple_point",
    "silent_plain", "crater_labyrinth", "the_needle", "cinder_choke", "frostfire",
    "clash_of_crowns", "dark_side", "hades_gate",
]
OBJECTIVES = {"annihilation", "domination", "survival"}


def hex_dist(a, b):
    aq = a[0] - (a[1] - (a[1] & 1)) // 2
    bq = b[0] - (b[1] - (b[1] & 1)) // 2
    ax, az = aq, a[1]
    bx, bz = bq, b[1]
    return max(abs(ax - bx), abs(-ax - az + bx + bz), abs(az - bz))


def neighbors(c, r):
    if r & 1:
        return [(c + 1, r), (c, r - 1), (c - 1, r - 1), (c - 1, r), (c - 1, r + 1), (c, r + 1)]
    return [(c + 1, r), (c + 1, r - 1), (c, r - 1), (c - 1, r - 1), (c - 1, r), (c, r + 1)]


def reachable_component(grid, w, h, start):
    seen = {start}
    stack = [start]
    comp = []
    while stack:
        c, r = stack.pop()
        comp.append((c, r))
        for nc, nr in neighbors(c, r):
            if 0 <= nc < w and 0 <= nr < h and (nc, nr) not in seen and grid[nr][nc] in BUILDABLE:
                seen.add((nc, nr))
                stack.append((nc, nr))
    return comp


def check_map(path, errors):
    with open(path, "r", encoding="utf-8") as fh:
        data = json.load(fh)
    mid = data.get("id", os.path.basename(path))
    prefix = mid
    for key in ["id", "name", "environment", "description", "size", "difficulty",
                "seed", "terrain", "starts", "objective", "unlock", "tags"]:
        if key not in data:
            errors.append("%s: missing key %s" % (prefix, key))
    if data["id"] != os.path.basename(path)[:-5]:
        errors.append("%s: id does not match filename" % prefix)
    w, h = data["size"]
    if not (14 <= w <= 26 and 10 <= h <= 18):
        errors.append("%s: size out of range %s" % (prefix, data["size"]))
    terrain = data["terrain"]
    if len(terrain) != h:
        errors.append("%s: terrain has %d rows, expected %d" % (prefix, len(terrain), h))
    for i, row in enumerate(terrain):
        if len(row) != w:
            errors.append("%s: row %d width %d != %d" % (prefix, i, len(row), w))
        bad = set(row) - TERRAIN_CHARS
        if bad:
            errors.append("%s: row %d invalid chars %s" % (prefix, i, sorted(bad)))
    grid = [list(row) for row in terrain]
    starts = [(s["q"], s["r"]) for s in data["starts"]]
    if len(starts) not in (2, 3, 4):
        errors.append("%s: start count %d not in (2,3,4)" % (prefix, len(starts)))
    for s in starts:
        if not (0 <= s[0] < w and 0 <= s[1] < h):
            errors.append("%s: start %s out of bounds" % (prefix, s))
        elif grid[s[1]][s[0]] not in BUILDABLE:
            errors.append("%s: start %s on blocked %s" % (prefix, s, grid[s[1]][s[0]]))
    obj = data["objective"]
    otype = obj.get("type")
    value = obj.get("value")
    target = obj.get("target")
    if otype not in OBJECTIVES:
        errors.append("%s: invalid objective type %s" % (prefix, otype))
    if not isinstance(value, int) or value <= 0:
        errors.append("%s: invalid objective value %s" % (prefix, value))
    if not isinstance(target, int) or target < 0:
        errors.append("%s: invalid objective target %s" % (prefix, target))
    if otype == "domination" and target <= 0:
        errors.append("%s: domination needs positive target" % prefix)
    if otype == "survival" and target != 0:
        errors.append("%s: survival target must be 0" % prefix)
    for s in starts:
        if not (0 <= s[0] < w and 0 <= s[1] < h):
            continue
        open_near = sum(1 for c in range(w) for r in range(h)
                        if 0 < hex_dist((c, r), s) <= 3 and grid[r][c] in BUILDABLE)
        if open_near < 8:
            errors.append("%s: start %s has only %d buildable neighbors" % (prefix, s, open_near))
        comp = reachable_component(grid, w, h, s)
        ore = sum(1 for c, r in comp if grid[r][c] == "O" and hex_dist((c, r), s) <= 9)
        if ore < 3:
            errors.append("%s: start %s has only %d reachable ore" % (prefix, s, ore))
    digest = hashlib.sha256("\n".join(terrain).encode("utf-8")).hexdigest()
    return {
        "id": data["id"],
        "environment": data["environment"],
        "size": tuple(data["size"]),
        "starts": len(starts),
        "hash": digest,
        "objective": otype,
    }


def main():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    maps_dir = os.path.join(root, "game", "maps")
    files = sorted(f for f in os.listdir(maps_dir) if f.endswith(".json"))
    errors = []
    if len(files) != 22:
        errors.append("expected exactly 22 map files, found %d" % len(files))
    ids = sorted(f[:-5] for f in files)
    if ids != sorted(REQUIRED_IDS):
        errors.append("map id set mismatch: missing %s, extra %s" % (
            sorted(set(REQUIRED_IDS) - set(ids)), sorted(set(ids) - set(REQUIRED_IDS))))
    summaries = [check_map(os.path.join(maps_dir, f), errors) for f in files]
    hashes = [s["hash"] for s in summaries]
    if len(hashes) != len(set(hashes)):
        errors.append("duplicate terrain layout hash detected")
    envs = set(s["environment"] for s in summaries)
    sizes = set(s["size"] for s in summaries)
    start_counts = set(s["starts"] for s in summaries)
    if len(envs) < 6:
        errors.append("only %d distinct environments" % len(envs))
    if len(sizes) < 8:
        errors.append("only %d distinct sizes" % len(sizes))
    if start_counts != {2, 3, 4}:
        errors.append("start counts vary incorrectly: %s" % sorted(start_counts))
    widths = [s["size"][0] for s in summaries]
    heights = [s["size"][1] for s in summaries]
    if min(widths) > 14 or max(widths) < 26 or min(heights) > 10 or max(heights) < 18:
        errors.append("size range does not span 14..26 by 10..18")
    print("files: %d" % len(files))
    print("unique layouts: %d" % len(set(hashes)))
    print("environments: %d %s" % (len(envs), sorted(envs)))
    print("sizes: %d, width %d..%d, height %d..%d" % (len(sizes), min(widths), max(widths), min(heights), max(heights)))
    print("start counts: %s" % sorted(start_counts))
    print("objectives: %s" % sorted(set(s["objective"] for s in summaries)))
    if errors:
        for e in errors:
            print("FAIL: %s" % e)
        print("VALIDATION FAILED (%d problems)" % len(errors))
        return 1
    print("VALIDATION PASSED")
    return 0


if __name__ == "__main__":
    sys.exit(main())
