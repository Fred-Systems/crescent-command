import hashlib
import json
import math
import os
import random

BUILDABLE = set("POIFX")

MAPS = [
    {
        "id": "cradle_basin", "name": "Cradle Basin", "environment": "lunar_plain",
        "size": [18, 12], "difficulty": 1, "seed": 101, "starts": [[2, 6], [15, 5]],
        "motif": "basin", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 0, "tags": ["intro", "symmetrical"],
        "description": "A shallow lunar basin ringed by broken highlands, ideal for a first clash."
    },
    {
        "id": "shackleton_rim", "name": "Shackleton Rim", "environment": "crater_field",
        "size": [20, 13], "difficulty": 2, "seed": 102, "starts": [[2, 6], [17, 6]],
        "motif": "concentric", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 1, "tags": ["craters", "symmetrical"],
        "description": "Two nested crater rings guard the ore-rich annulus of an ancient impact."
    },
    {
        "id": "copernicus_spur", "name": "Copernicus Spur", "environment": "highlands",
        "size": [22, 14], "difficulty": 2, "seed": 103, "starts": [[2, 4], [19, 9]],
        "motif": "ridge_lanes", "objective": {"type": "domination", "value": 5, "target": 120},
        "unlock": 2, "tags": ["lanes", "asymmetrical"],
        "description": "Parallel ridge walls split the spur into three narrow, ore-bearing lanes."
    },
    {
        "id": "tail_of_hygebra", "name": "Tail of Hygebga", "environment": "lunar_plain",
        "size": [24, 16], "difficulty": 3, "seed": 104, "starts": [[2, 3], [21, 12], [12, 8]],
        "motif": "diagonal_spine", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 3, "tags": ["three_way", "ridge"],
        "description": "A broken spine of mountains cuts the long Hygebga plain into warring wedges."
    },
    {
        "id": "red_sands", "name": "Red Sands", "environment": "asteroid",
        "size": [20, 14], "difficulty": 3, "seed": 105, "starts": [[2, 7], [17, 6]],
        "motif": "asteroid", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 4, "tags": ["scattered", "rocks"],
        "description": "Iron-rich regolith hides scattered boulders and treacherous impact pits."
    },
    {
        "id": "vesta_forge", "name": "Vesta Forge", "environment": "industrial",
        "size": [22, 14], "difficulty": 3, "seed": 106, "starts": [[2, 7], [19, 6]],
        "motif": "industrial_grid", "objective": {"type": "domination", "value": 6, "target": 150},
        "unlock": 5, "tags": ["grid", "industrial"],
        "description": "A grid of factory blocks and service walls turned into a fortified battlefield."
    },
    {
        "id": "glacier_run", "name": "Glacier Run", "environment": "frozen_moon",
        "size": [24, 15], "difficulty": 3, "seed": 107, "starts": [[2, 7], [21, 7]],
        "motif": "ice_channels", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 6, "tags": ["ice", "channel"],
        "description": "A winding ice channel offers the only soft ground between two frozen banks."
    },
    {
        "id": "europa_shelf", "name": "Europa Shelf", "environment": "frozen_moon",
        "size": [20, 12], "difficulty": 3, "seed": 108, "starts": [[2, 3], [17, 9], [10, 2]],
        "motif": "ice_shelves", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 7, "tags": ["three_way", "ice"],
        "description": "Broad ice shelves are split by deep fractures and dark, round melt lakes."
    },
    {
        "id": "ember_fields", "name": "Ember Fields", "environment": "volcanic",
        "size": [22, 16], "difficulty": 4, "seed": 109, "starts": [[2, 4], [19, 11], [11, 8]],
        "motif": "lava_rivers", "objective": {"type": "domination", "value": 6, "target": 150},
        "unlock": 8, "tags": ["three_way", "lava"],
        "description": "Meandering lava rivers divide the ember fields into three contested islands."
    },
    {
        "id": "kilauea_vent", "name": "Kilauea Vent", "environment": "volcanic",
        "size": [18, 14], "difficulty": 4, "seed": 110, "starts": [[2, 7], [15, 6]],
        "motif": "central_vent", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 9, "tags": ["concentric", "lava"],
        "description": "A glowing vent sits at the heart of a ring of lava and collapsed basalt."
    },
    {
        "id": "foundry_row", "name": "Foundry Row", "environment": "industrial",
        "size": [24, 14], "difficulty": 4, "seed": 111, "starts": [[2, 7], [21, 6]],
        "motif": "factory_rows", "objective": {"type": "domination", "value": 7, "target": 180},
        "unlock": 10, "tags": ["rails", "industrial"],
        "description": "Long foundry rails and repeated conveyor rows create fast, dangerous lanes."
    },
    {
        "id": "orbital_dock", "name": "Orbital Dock", "environment": "contested",
        "size": [26, 18], "difficulty": 4, "seed": 112, "starts": [[2, 3], [23, 14], [2, 14], [23, 3]],
        "motif": "dock_platforms", "objective": {"type": "domination", "value": 8, "target": 180},
        "unlock": 11, "tags": ["four_way", "platforms"],
        "description": "Four docking platforms float over the void, joined by fragile central spans."
    },
    {
        "id": "iron_vein", "name": "Iron Vein", "environment": "highlands",
        "size": [20, 16], "difficulty": 4, "seed": 113, "starts": [[2, 8], [17, 7]],
        "motif": "ore_veins", "objective": {"type": "domination", "value": 6, "target": 150},
        "unlock": 12, "tags": ["ore", "diagonal"],
        "description": "Diagonal seams of exposed ore run beneath the shoulders of the highlands."
    },
    {
        "id": "triple_point", "name": "Triple Point", "environment": "contested",
        "size": [24, 16], "difficulty": 4, "seed": 114, "starts": [[3, 4], [20, 4], [12, 13]],
        "motif": "tri_sectors", "objective": {"type": "domination", "value": 7, "target": 180},
        "unlock": 13, "tags": ["three_way", "contested"],
        "description": "Three ridges meet at a contested ore bowl that all three powers covet."
    },
    {
        "id": "silent_plain", "name": "Silent Plain", "environment": "lunar_plain",
        "size": [14, 10], "difficulty": 1, "seed": 115, "starts": [[2, 5], [11, 4]],
        "motif": "open_plain", "objective": {"type": "survival", "value": 180, "target": 0},
        "unlock": 14, "tags": ["small", "open"],
        "description": "A compact, almost empty plain where a quick raid can decide everything."
    },
    {
        "id": "crater_labyrinth", "name": "Crater Labyrinth", "environment": "crater_field",
        "size": [22, 16], "difficulty": 5, "seed": 116, "starts": [[2, 8], [19, 7]],
        "motif": "crater_maze", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 15, "tags": ["maze", "craters"],
        "description": "A dense field of pits forms a maze of narrow, ambush-ready corridors."
    },
    {
        "id": "the_needle", "name": "The Needle", "environment": "highlands",
        "size": [18, 16], "difficulty": 5, "seed": 117, "starts": [[2, 8], [15, 7]],
        "motif": "needle_spine", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 16, "tags": ["choke", "vertical"],
        "description": "A single towering ridge wall divides the map, pierced by only two passes."
    },
    {
        "id": "cinder_choke", "name": "Cinder Choke", "environment": "volcanic",
        "size": [20, 12], "difficulty": 5, "seed": 118, "starts": [[2, 6], [17, 5]],
        "motif": "cinder_choke", "objective": {"type": "survival", "value": 240, "target": 0},
        "unlock": 17, "tags": ["choke", "lava"],
        "description": "A lava curtain blocks the whole map except for one blistering stone bridge."
    },
    {
        "id": "frostfire", "name": "Frostfire", "environment": "contested",
        "size": [22, 14], "difficulty": 5, "seed": 119, "starts": [[2, 7], [19, 6]],
        "motif": "frostfire", "objective": {"type": "domination", "value": 7, "target": 180},
        "unlock": 18, "tags": ["ice", "lava", "asymmetrical"],
        "description": "An ice field and a lava field grind against each other along a molten seam."
    },
    {
        "id": "clash_of_crowns", "name": "Clash of Crowns", "environment": "contested",
        "size": [26, 16], "difficulty": 5, "seed": 120, "starts": [[3, 3], [22, 12], [3, 12], [22, 3]],
        "motif": "four_crowns", "objective": {"type": "domination", "value": 8, "target": 200},
        "unlock": 19, "tags": ["four_way", "contested"],
        "description": "Four fortified corners face off around a crown of exposed ore."
    },
    {
        "id": "dark_side", "name": "Dark Side", "environment": "lunar_plain",
        "size": [24, 18], "difficulty": 5, "seed": 121, "starts": [[2, 9], [21, 8]],
        "motif": "dark_maria", "objective": {"type": "survival", "value": 300, "target": 0},
        "unlock": 20, "tags": ["large", "irregular"],
        "description": "Vast black maria and bright highlands make navigation a deadly art."
    },
    {
        "id": "hades_gate", "name": "Hades Gate", "environment": "volcanic",
        "size": [26, 18], "difficulty": 5, "seed": 122, "starts": [[2, 4], [23, 13], [2, 13], [23, 4]],
        "motif": "lava_gates", "objective": {"type": "annihilation", "value": 1, "target": 0},
        "unlock": 21, "tags": ["four_way", "lava"],
        "description": "Four lava rivers feed a burning gate that no army has ever crossed twice."
    }
]


def hex_dist(a, b):
    aq = a[0] - (a[1] - (a[1] & 1)) // 2
    bq = b[0] - (b[1] - (b[1] & 1)) // 2
    ax, az = aq, a[1]
    bx, bz = bq, b[1]
    ay = -ax - az
    by = -bx - bz
    return max(abs(ax - bx), abs(ay - by), abs(az - bz))


def inb(w, h, c, r):
    return 0 <= c < w and 0 <= r < h


def put(g, w, h, c, r, ch):
    if inb(w, h, c, r):
        g[r][c] = ch


def disc(g, w, h, cx, cy, rad, ch, ring=False):
    for r in range(max(0, cy - rad), min(h, cy + rad + 1)):
        for c in range(max(0, cx - rad), min(w, cx + rad + 1)):
            d = hex_dist((c, r), (cx, cy))
            if (ring and d == rad) or (not ring and d <= rad):
                put(g, w, h, c, r, ch)


def seg(g, w, h, a, b, rad, ch):
    steps = max(abs(b[0] - a[0]), abs(b[1] - a[1])) * 3 + 1
    for i in range(steps + 1):
        t = i / steps
        c = round(a[0] + (b[0] - a[0]) * t)
        r = round(a[1] + (b[1] - a[1]) * t)
        if rad <= 0:
            put(g, w, h, c, r, ch)
        else:
            disc(g, w, h, c, r, rad, ch)


def scatter(g, w, h, rng, ch, count, rmin=1, rmax=1):
    for _ in range(count):
        c = rng.randrange(w)
        r = rng.randrange(h)
        disc(g, w, h, c, r, rng.randint(rmin, rmax), ch)


def ore_cluster(g, w, h, rng, c, r, count):
    placed = 0
    tries = 0
    while placed < count and tries < count * 12:
        tries += 1
        cc = c + rng.randint(-3, 3)
        rr = r + rng.randint(-2, 2)
        if not inb(w, h, cc, rr):
            continue
        if g[rr][cc] == "O":
            continue
        g[rr][cc] = "O"
        placed += 1


def neighbors(c, r):
    if r & 1:
        return [(c + 1, r), (c, r - 1), (c - 1, r - 1), (c - 1, r), (c - 1, r + 1), (c, r + 1)]
    return [(c + 1, r), (c + 1, r - 1), (c, r - 1), (c - 1, r - 1), (c - 1, r), (c, r + 1)]


def m_basin(g, w, h, rng):
    for r in range(h):
        for c in range(w):
            if r in (0, h - 1) or c in (0, w - 1):
                g[r][c] = "R"
    for c in range(3, w - 3):
        if abs(c - w // 2) > 2:
            g[0][c] = "P"
            g[h - 1][c] = "P"
    for _ in range(6):
        disc(g, w, h, rng.randint(3, w - 4), rng.randint(2, h - 3), 1, "C")
    for pos in [(4, h // 2), (w - 5, h // 2), (w // 2, 2), (w // 2, h - 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_concentric(g, w, h, rng):
    cx, cy = w // 2, h // 2
    outer = min(w, h) // 2 - 1
    inner = max(2, outer - 3)
    disc(g, w, h, cx, cy, outer, "C", ring=True)
    disc(g, w, h, cx, cy, inner, "C", ring=True)
    for k in range(4):
        ang = k * math.pi / 2 + rng.uniform(-0.25, 0.25)
        gc = round(cx + math.cos(ang) * outer)
        gr = round(cy + math.sin(ang) * outer * 0.8)
        disc(g, w, h, gc, gr, 1, "P")
        disc(g, w, h, gc, gr, 2, "P")
    scatter(g, w, h, rng, "C", 4, 1, 1)
    for k in range(5):
        ang = k * math.tau / 5
        oc = round(cx + math.cos(ang) * (outer - 1))
        orr = round(cy + math.sin(ang) * (outer - 1) * 0.8)
        ore_cluster(g, w, h, rng, oc, orr, 3)
    ore_cluster(g, w, h, rng, cx, cy, 3)


def m_ridge_lanes(g, w, h, rng):
    cols = [w // 3 - 1, 2 * w // 3]
    for c in cols:
        for r in range(h):
            put(g, w, h, c, r, "R")
    for c in cols:
        for gap in [rng.randint(1, h // 3), rng.randint(h // 2, h - 2)]:
            disc(g, w, h, c, gap, 1, "P")
            disc(g, w, h, c, gap, 2, "P")
        for r in range(1, h - 1, 5):
            put(g, w, h, c + 1, r, "R")
            put(g, w, h, c - 1, r + 1, "R")
    ore_cluster(g, w, h, rng, w // 6, h // 3, 5)
    ore_cluster(g, w, h, rng, w // 2, 2 * h // 3, 5)
    ore_cluster(g, w, h, rng, w - w // 6, h // 2, 5)
    scatter(g, w, h, rng, "C", 4, 1, 1)


def m_diagonal_spine(g, w, h, rng):
    seg(g, w, h, (2, 1), (w - 3, h - 2), 1, "R")
    for k in range(1, 4):
        t = k / 4
        gc = round(2 + (w - 5) * t)
        gr = round(1 + (h - 3) * t)
        disc(g, w, h, gc, gr, 2, "P")
    for k in range(8):
        t = rng.uniform(0.1, 0.9)
        cc = round(2 + (w - 5) * t)
        rr = round(1 + (h - 3) * t)
        disc(g, w, h, cc + rng.choice([-3, 3]), rr + rng.choice([-2, 2]), 1, "C")
    for pos in [(4, h - 4), (w - 5, 3), (w // 2, h // 2), (5, 4), (w - 5, h - 4)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_asteroid(g, w, h, rng):
    for _ in range(int(w * h * 0.05)):
        c = rng.randrange(1, w - 1)
        r = rng.randrange(1, h - 1)
        disc(g, w, h, c, r, 1, rng.choice(["C", "C", "R"]))
    for _ in range(int(w * h * 0.04)):
        c = rng.randrange(w)
        r = rng.randrange(h)
        g[r][c] = rng.choice(["C", "R"])
    for k in range(6):
        ore_cluster(g, w, h, rng, rng.randint(2, w - 3), rng.randint(2, h - 3), 4)


def m_industrial_grid(g, w, h, rng):
    for r in range(h):
        for c in range(w):
            g[r][c] = "F"
    vcols = [w // 4, w // 2, 3 * w // 4]
    hrows = [h // 3, 2 * h // 3]
    for c in vcols:
        for r in range(1, h - 1):
            if r % 5 not in (0, 1):
                put(g, w, h, c, r, "R")
    for r in hrows:
        for c in range(1, w - 1):
            if c % 6 not in (0, 1, 2):
                put(g, w, h, c, r, "R")
    for k in range(7):
        c = rng.randrange(2, w - 2)
        r = rng.randrange(2, h - 2)
        if g[r][c] == "F":
            g[r][c] = "X"
    for pos in [(3, 3), (w - 4, h - 4), (w // 2, 2), (w // 2, h - 3), (3, h - 3), (w - 4, 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_ice_channels(g, w, h, rng):
    mid = h // 2
    ice_cells = []
    for c in range(1, w - 1):
        cc = round(mid + math.sin(c * 0.5) * (h // 5))
        for dc in range(-1, 2):
            for dr in range(-2, 3):
                if hex_dist((c + dc, cc + dr), (c, cc)) <= 2:
                    put(g, w, h, c + dc, cc + dr, "I")
                    ice_cells.append((c + dc, cc + dr))
    for c, r in ice_cells:
        for nc, nr in neighbors(c, r):
            if inb(w, h, nc, nr) and g[nr][nc] == "P" and rng.random() < 0.28:
                g[nr][nc] = "R"
    for _ in range(6):
        disc(g, w, h, rng.randrange(2, w - 2), rng.randrange(2, h - 2), 1, "C")
    for pos in [(3, 3), (w - 4, h - 4), (w // 2, 3), (w // 2, h - 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_ice_shelves(g, w, h, rng):
    for r in range(h):
        for c in range(w):
            if r < h // 2 - 1 + round(math.sin(c * 0.7)) or r > h // 2 + 2 + round(math.cos(c * 0.6)):
                g[r][c] = "I"
    for k in range(4):
        a = (rng.randint(1, w // 2), rng.randint(1, h - 2))
        b = (rng.randint(w // 2, w - 2), rng.randint(1, h - 2))
        seg(g, w, h, a, b, 0, "R")
        gc = rng.randint(1, w - 2)
        gr = rng.randint(1, h - 2)
        disc(g, w, h, gc, gr, 2, "P")
    for _ in range(5):
        disc(g, w, h, rng.randrange(2, w - 2), rng.randrange(2, h - 2), 1, "C")
    for pos in [(3, 3), (w - 4, h - 4), (w // 2, h // 2), (3, h - 3), (w - 4, 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_lava_rivers(g, w, h, rng):
    for k in range(3):
        x0 = round(w * (k + 1) / 4)
        pts = []
        for r in range(h):
            c = x0 + round(math.sin(r * 0.7 + k * 2) * (w // 9))
            pts.append((c, r))
        for i, (c, r) in enumerate(pts):
            if h // 3 <= i <= h // 3 + 2 or 2 * h // 3 <= i <= 2 * h // 3 + 2:
                continue
            disc(g, w, h, c, r, 1, "L")
            for nc, nr in neighbors(c, r):
                if inb(w, h, nc, nr) and g[nr][nc] == "P" and rng.random() < 0.5:
                    g[nr][nc] = "R"
    for _ in range(5):
        disc(g, w, h, rng.randrange(2, w - 2), rng.randrange(2, h - 2), 1, "C")
    for pos in [(3, 3), (w - 4, h - 4), (w // 2, 2), (4, h - 4), (w - 5, 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_central_vent(g, w, h, rng):
    cx, cy = w // 2, h // 2
    disc(g, w, h, cx, cy, 2, "C")
    disc(g, w, h, cx, cy, 3, "L", ring=True)
    disc(g, w, h, cx, cy, 4, "L", ring=True)
    for k in range(2):
        ang = k * math.pi + rng.uniform(-0.2, 0.2)
        gc = round(cx + math.cos(ang) * 4)
        gr = round(cy + math.sin(ang) * 4)
        disc(g, w, h, gc, gr, 1, "P")
    disc(g, w, h, cx, cy, 5, "R", ring=True)
    for k in range(3):
        ang = k * math.tau / 3
        cc = round(cx + math.cos(ang) * 6)
        rr = round(cy + math.sin(ang) * 5)
        disc(g, w, h, cc, rr, 2, "P")
        ore_cluster(g, w, h, rng, cc, rr, 4)
    scatter(g, w, h, rng, "C", 3, 1, 1)


def m_factory_rows(g, w, h, rng):
    for r in range(h):
        for c in range(w):
            g[r][c] = "F"
    for r in [h // 4, h // 2, 3 * h // 4]:
        for c in range(1, w - 1):
            if c % 6 not in (0, 1):
                put(g, w, h, c, r, "R")
    for k in range(8):
        c = rng.randrange(2, w - 2)
        r = rng.randrange(2, h - 2)
        if g[r][c] == "F":
            g[r][c] = "X"
    for r in [h // 4 + 2, h // 2 + 2, 3 * h // 4 + 2]:
        for c in range(2, w - 2, 4):
            if inb(w, h, c, r) and g[r][c] != "R":
                g[r][c] = "O"
    scatter(g, w, h, rng, "C", 3, 1, 1)


def m_dock_platforms(g, w, h, rng):
    for r in range(h):
        for c in range(w):
            g[r][c] = "C"
    zones = [
        (1, 1, w // 2 - 2, h // 2 - 2),
        (w // 2 + 1, 1, w - 2, h // 2 - 2),
        (1, h // 2 + 2, w // 2 - 2, h - 2),
        (w // 2 + 1, h // 2 + 2, w - 2, h - 2),
    ]
    for c0, r0, c1, r1 in zones:
        for r in range(r0, r1 + 1):
            for c in range(c0, c1 + 1):
                g[r][c] = "F"
    for c in range(2, w - 2):
        put(g, w, h, c, h // 2, "F")
        put(g, w, h, c, h // 2 + 1, "F")
    for r in range(2, h - 2):
        put(g, w, h, w // 2, r, "F")
        put(g, w, h, w // 2 - 1, r, "F")
    for c0, r0, c1, r1 in zones:
        ore_cluster(g, w, h, rng, (c0 + c1) // 2, (r0 + r1) // 2, 4)
    ore_cluster(g, w, h, rng, w // 2, h // 2, 5)
    for k in range(6):
        put(g, w, h, rng.randrange(1, w - 1), rng.randrange(1, h - 1), "X")


def m_ore_veins(g, w, h, rng):
    for off in [2, w // 2, w - 4]:
        for r in range(h):
            if r % 5 == 0:
                continue
            c = off + round(r * (w - 5) / h) - (w - 5) // 2
            put(g, w, h, c, r, "O")
            if r % 3 == 0:
                put(g, w, h, c + 1, r, "O")
            put(g, w, h, c - 2, r, "R")
            put(g, w, h, c + 2, r, "R")
    for _ in range(6):
        disc(g, w, h, rng.randrange(2, w - 2), rng.randrange(2, h - 2), 1, "C")
    for pos in [(3, 3), (w - 4, h - 4), (w // 2, 2)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_tri_sectors(g, w, h, rng):
    cx, cy = w // 2, h // 2
    disc(g, w, h, cx, cy, 3, "O")
    disc(g, w, h, cx, cy, 1, "C")
    for target in [(1, 1), (w - 2, 1), (w // 2, h - 2)]:
        seg(g, w, h, (cx, cy), target, 1, "R")
        seg(g, w, h, (cx + round((target[0] - cx) * 0.55), cy + round((target[1] - cy) * 0.55)), target, 1, "P")
        seg(g, w, h, (cx + round((target[0] - cx) * 0.6), cy + round((target[1] - cy) * 0.6)), target, 2, "P")
    for pos in [(4, h - 4), (w - 5, h - 4), (w // 2, 2)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)
    scatter(g, w, h, rng, "C", 3, 1, 1)


def m_open_plain(g, w, h, rng):
    for _ in range(3):
        disc(g, w, h, rng.randint(3, w - 4), rng.randint(2, h - 3), 1, "C")
    for c in range(4, w - 4):
        if c % 3:
            put(g, w, h, c, 1, "R")
            put(g, w, h, c + 1, h - 2, "R")
    for pos in [(4, h // 2), (w - 5, h // 2), (w // 2, 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_crater_maze(g, w, h, rng):
    for r in range(2, h - 1, 3):
        for c in range(2, w - 1, 4):
            if rng.random() < 0.78:
                cc = c + rng.choice([-1, 0, 0, 1])
                rr = r + rng.choice([-1, 0, 0, 1])
                disc(g, w, h, cc, rr, rng.choice([1, 1, 2]), "C")
    for k in range(3):
        seg(g, w, h, (1, rng.randint(1, h - 2)), (w - 2, rng.randint(1, h - 2)), 0, "P")
    for k in range(6):
        ore_cluster(g, w, h, rng, rng.randint(2, w - 3), rng.randint(2, h - 3), 3)


def m_needle_spine(g, w, h, rng):
    col = w // 2
    for r in range(h):
        put(g, w, h, col, r, "R")
        put(g, w, h, col + 1, r, "R")
    for gap in [rng.randint(2, h // 3), rng.randint(2 * h // 3, h - 3)]:
        disc(g, w, h, col, gap, 2, "P")
    for _ in range(6):
        c = col + rng.choice([-4, -3, 3, 4])
        disc(g, w, h, c, rng.randint(2, h - 3), 1, "C")
    for pos in [(4, h // 2), (w - 5, h // 2), (4, 3), (w - 5, h - 4)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_cinder_choke(g, w, h, rng):
    col = w // 2
    for r in range(h):
        put(g, w, h, col, r, "L")
        put(g, w, h, col - 1, r, "R")
        put(g, w, h, col + 1, r, "R")
    for r in range(h // 2 - 1, h // 2 + 2):
        for c in range(col - 2, col + 3):
            put(g, w, h, c, r, "P")
    for _ in range(5):
        c = col + rng.choice([-5, -4, 4, 5])
        disc(g, w, h, c, rng.randint(2, h - 3), 1, "C")
    for pos in [(4, h // 2), (w - 5, h // 2), (4, 2), (w - 5, h - 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_frostfire(g, w, h, rng):
    mid = w // 2
    for r in range(h):
        for c in range(w):
            edge = mid + round(math.sin(r * 0.55) * 2)
            if c < edge - 1:
                g[r][c] = "I"
            elif c > edge + 1:
                g[r][c] = rng.choice(["P", "P", "R", "L"])
            else:
                g[r][c] = "P"
    for k in range(4):
        r = rng.randint(1, h - 2)
        seg(g, w, h, (rng.randint(1, mid - 2), r), (rng.randint(1, mid - 2), min(h - 2, r + 3)), 0, "R")
    for _ in range(5):
        disc(g, w, h, rng.randrange(2, w - 2), rng.randrange(2, h - 2), 1, "C")
    for pos in [(3, 3), (w - 4, h - 4), (mid, h // 2), (3, h - 3), (w - 4, 3)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


def m_four_crowns(g, w, h, rng):
    cx, cy = w // 2, h // 2
    disc(g, w, h, cx, cy, 3, "O")
    disc(g, w, h, cx, cy, 1, "C")
    corners = [(4, 4), (w - 5, 4), (4, h - 5), (w - 5, h - 5)]
    for c, r in corners:
        disc(g, w, h, c, r, 2, "R", ring=True)
        gc = c + (1 if c < cx else -1)
        gr = r + (1 if r < cy else -1)
        disc(g, w, h, gc, gr, 1, "P")
        ore_cluster(g, w, h, rng, c, r, 3)
    for c, r in corners:
        seg(g, w, h, (c, r), (cx, cy), 0, "P")
    scatter(g, w, h, rng, "C", 5, 1, 1)


def m_dark_maria(g, w, h, rng):
    for k in range(5):
        c = rng.randint(3, w - 4)
        r = rng.randint(2, h - 3)
        rad = rng.randint(2, 3)
        disc(g, w, h, c, r, rad, "C")
        for i in range(rad * 2):
            ac = c + round(math.cos(i) * (rad + 1))
            ar = r + round(math.sin(i) * (rad + 1))
            put(g, w, h, ac, ar, "C")
    for k in range(5):
        a = (rng.randint(1, w - 2), rng.randint(1, h - 2))
        b = (rng.randint(1, w - 2), rng.randint(1, h - 2))
        seg(g, w, h, a, b, 0, "R")
    for k in range(7):
        ore_cluster(g, w, h, rng, rng.randint(2, w - 3), rng.randint(2, h - 3), 4)


def m_lava_gates(g, w, h, rng):
    cx, cy = w // 2, h // 2
    disc(g, w, h, cx, cy, 2, "C")
    disc(g, w, h, cx, cy, 3, "L", ring=True)
    for k in range(4):
        ang = k * math.pi / 2
        gc = round(cx + math.cos(ang) * 3)
        gr = round(cy + math.sin(ang) * 3)
        disc(g, w, h, gc, gr, 1, "P")
        edge = round(cx + math.cos(ang) * (w // 2))
        erow = round(cy + math.sin(ang) * (h // 2))
        steps = max(abs(edge - gc), abs(erow - gr)) * 3 + 1
        for i in range(steps + 1):
            if i % 9 in (4, 5, 6):
                continue
            t = i / steps
            cc = round(gc + (edge - gc) * t)
            rr = round(gr + (erow - gr) * t)
            put(g, w, h, cc, rr, "L")
            for nc, nr in neighbors(cc, rr):
                if inb(w, h, nc, nr) and g[nr][nc] == "P" and rng.random() < 0.4:
                    g[nr][nc] = "R"
    for pos in [(3, 3), (w - 4, h - 4), (3, h - 4), (w - 4, 3), (cx, 3), (cx, h - 4)]:
        ore_cluster(g, w, h, rng, pos[0], pos[1], 4)


MOTIFS = {
    "basin": m_basin,
    "concentric": m_concentric,
    "ridge_lanes": m_ridge_lanes,
    "diagonal_spine": m_diagonal_spine,
    "asteroid": m_asteroid,
    "industrial_grid": m_industrial_grid,
    "ice_channels": m_ice_channels,
    "ice_shelves": m_ice_shelves,
    "lava_rivers": m_lava_rivers,
    "central_vent": m_central_vent,
    "factory_rows": m_factory_rows,
    "dock_platforms": m_dock_platforms,
    "ore_veins": m_ore_veins,
    "tri_sectors": m_tri_sectors,
    "open_plain": m_open_plain,
    "crater_maze": m_crater_maze,
    "needle_spine": m_needle_spine,
    "cinder_choke": m_cinder_choke,
    "frostfire": m_frostfire,
    "four_crowns": m_four_crowns,
    "dark_maria": m_dark_maria,
    "lava_gates": m_lava_gates,
}


def component_of(g, w, h, start):
    seen = {start}
    stack = [start]
    comp = []
    while stack:
        c, r = stack.pop()
        comp.append((c, r))
        for nc, nr in neighbors(c, r):
            if inb(w, h, nc, nr) and (nc, nr) not in seen and g[nr][nc] in BUILDABLE:
                seen.add((nc, nr))
                stack.append((nc, nr))
    return comp


def carve(g, w, h, a, b, fill):
    cur = a
    for _ in range(w * h * 4):
        if cur == b:
            return
        opts = [n for n in neighbors(*cur) if inb(w, h, *n)]
        nxt = min(opts, key=lambda n: hex_dist(n, b))
        if g[nxt[1]][nxt[0]] not in BUILDABLE:
            g[nxt[1]][nxt[0]] = fill
        cur = nxt


def repair(g, w, h, rng, starts, fill):
    starts = [tuple(s) for s in starts]
    for s in starts:
        g[s[1]][s[0]] = "P"
    for s in starts:
        tiles = [tile for tile in ((c, r) for r in range(h) for c in range(w))
                 if 0 < hex_dist(tile, s) <= 3]
        open_tiles = [t for t in tiles if g[t[1]][t[0]] in BUILDABLE]
        if len(open_tiles) < 12:
            blocked = [t for t in tiles if g[t[1]][t[0]] not in BUILDABLE]
            blocked.sort(key=lambda t: hex_dist(t, s))
            for c, r in blocked:
                if len(open_tiles) >= 12:
                    break
                g[r][c] = fill
                open_tiles.append((c, r))
    for i in range(len(starts) - 1):
        a, b = starts[i], starts[i + 1]
        ca = component_of(g, w, h, a)
        if b not in ca:
            carve(g, w, h, a, b, fill)
    comps = [set(component_of(g, w, h, s)) for s in starts]
    for s, comp in zip(starts, comps):
        ore = [t for t in comp if g[t[1]][t[0]] == "O" and hex_dist(t, s) <= 9]
        if len(ore) < 3:
            cand = [t for t in comp if 2 <= hex_dist(t, s) <= 6 and g[t[1]][t[0]] != "O"]
            cand.sort(key=lambda t: (abs(hex_dist(t, s) - 4), hex_dist(t, s)))
            for c, r in cand:
                if len(ore) >= 3:
                    break
                g[r][c] = "O"
                ore.append((c, r))


def layout_hash(terrain):
    return hashlib.sha256("\n".join(terrain).encode("utf-8")).hexdigest()


def generate():
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    out_dir = os.path.join(root, "game", "maps")
    os.makedirs(out_dir, exist_ok=True)
    seen = set()
    for spec in MAPS:
        w, h = spec["size"]
        rng = random.Random(spec["seed"])
        g = [["P" for _ in range(w)] for _ in range(h)]
        MOTIFS[spec["motif"]](g, w, h, rng)
        fill = "F" if spec["environment"] == "industrial" else "P"
        repair(g, w, h, rng, spec["starts"], fill)
        terrain = ["".join(row) for row in g]
        digest = layout_hash(terrain)
        while digest in seen:
            rc = (hashlib.sha256((digest + spec["id"]).encode("utf-8")).hexdigest())
            cc = int(rc[:4], 16) % w
            rr = int(rc[4:8], 16) % h
            g[rr][cc] = "X"
            terrain = ["".join(row) for row in g]
            digest = layout_hash(terrain)
        seen.add(digest)
        obj = dict(spec["objective"])
        data = {
            "id": spec["id"],
            "name": spec["name"],
            "environment": spec["environment"],
            "description": spec["description"],
            "size": list(spec["size"]),
            "difficulty": spec["difficulty"],
            "seed": spec["seed"],
            "terrain": terrain,
            "starts": [{"q": c, "r": r} for c, r in spec["starts"]],
            "objective": obj,
            "unlock": spec["unlock"],
            "tags": list(spec["tags"]),
        }
        path = os.path.join(out_dir, spec["id"] + ".json")
        with open(path, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
    return len(MAPS)


if __name__ == "__main__":
    print("generated %d maps" % generate())
