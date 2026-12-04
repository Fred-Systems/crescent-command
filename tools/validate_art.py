from pathlib import Path
import hashlib
import itertools

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "game" / "assets" / "art"
PNG_SIG = b"\x89PNG\r\n\x1a\n"

TERRAIN = ("plain", "ore", "crater", "ridge", "ice", "lava", "industrial", "ruins")
BUILDINGS = (
    "hq", "command_relay", "solar_array", "fusion_core", "rtg_generator",
    "regolith_harvester", "helium_pump", "cable_node", "microwave_relay",
    "pulse_turret", "laser_battery", "point_defense", "shield_dome",
    "mortar_emplacement", "railgun", "siege_launcher", "missile_silo",
    "radar_array", "repair_bay", "research_lab", "emp_node", "decoy_beacon",
    "phase_spire", "jump_gate",
)
PROJECTILES = ("bolt", "shell", "missile", "plasma", "emp", "probe", "nova", "flak")
ICONS = ("flux", "ore", "shield", "radar")

EXPECTED = {}
for kind in TERRAIN:
    EXPECTED[f"terrain_{kind}.png"] = ((96, 84), True)
for bid in BUILDINGS:
    EXPECTED[f"buildings/{bid}.png"] = ((96, 96), True)
for kind in PROJECTILES:
    EXPECTED[f"proj_{kind}.png"] = ((64, 64), True)
for kind in ICONS:
    EXPECTED[f"icon_{kind}.png"] = ((64, 64), True)
EXPECTED["pod.png"] = ((64, 64), True)
EXPECTED["logo.png"] = ((1024, 512), True)
EXPECTED["space_bg.png"] = ((1024, 1024), False)


def check_file(name, size, transparent):
    path = ART / name
    assert path.is_file(), f"missing file: {name}"
    raw = path.read_bytes()
    assert raw[:8] == PNG_SIG, f"invalid PNG signature: {name}"
    with Image.open(path) as im:
        im.verify()
    with Image.open(path) as im:
        assert im.format == "PNG", f"not a PNG: {name}"
        assert im.size == size, f"wrong size: {name} is {im.size}, expected {size}"
        rgba = im.convert("RGBA")
        lo, hi = rgba.getchannel("A").getextrema()
        if transparent:
            assert lo == 0, f"missing transparency: {name}"
            assert hi > 180, f"no visible content: {name}"
            for corner in ((0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)):
                assert rgba.getpixel(corner)[3] == 0, f"opaque corner: {name}"
        else:
            assert lo == hi == 255, f"background must be opaque: {name}"
        extrema = rgba.getextrema()
        assert any(hi - lo > 20 for lo, hi in extrema[:3]), f"flat/blank image: {name}"
    return path, raw


def signature(path):
    with Image.open(path) as im:
        small = im.convert("RGBA").resize((24, 24), Image.Resampling.LANCZOS)
    return small.tobytes(), small.getchannel("A").tobytes()


def diff(a, b):
    return sum(abs(x - y) for x, y in zip(a, b)) / (len(a) * 255)


def main():
    assert ART.is_dir(), f"art directory missing: {ART}"
    checked = []
    for name, (size, transparent) in EXPECTED.items():
        checked.append(check_file(name, size, transparent))

    hashes = {}
    sigs = {}
    for name, (size, transparent) in EXPECTED.items():
        if name.startswith("buildings/"):
            path = ART / name
            hashes[name] = hashlib.sha256(path.read_bytes()).hexdigest()
            sigs[name] = signature(path)
    assert len(set(hashes.values())) == len(BUILDINGS), "duplicate building image bytes"

    pairs = []
    for (n1, (full1, sil1)), (n2, (full2, sil2)) in itertools.combinations(sigs.items(), 2):
        pairs.append((diff(full1, full2), diff(sil1, sil2), n1, n2))
    worst_full = min(pairs)
    worst_sil = min(pairs, key=lambda p: p[1])
    assert worst_full[0] > 0.05, f"buildings too similar (image): {worst_full}"
    assert worst_sil[1] > 0.035, f"buildings too similar (silhouette): {worst_sil}"

    found = {str(p.relative_to(ART)) for p in ART.rglob("*.png")}
    assert found == set(EXPECTED), f"unexpected files: {sorted(found - set(EXPECTED))}, missing: {sorted(set(EXPECTED) - found)}"

    total = sum(p.stat().st_size for p in ART.rglob("*.png"))
    assert total < 25 * 1024 * 1024, f"art exceeds 25 MB: {total} bytes"

    print(f"PASS: {len(EXPECTED)} PNGs validated, {total} bytes ({total / 1048576:.2f} MiB)")
    print(f"building uniqueness: {len(set(hashes.values()))}/{len(BUILDINGS)} unique, min image diff {worst_full[0]:.3f} ({worst_full[2]} vs {worst_full[3]}), min silhouette diff {worst_sil[1]:.3f}")
    print("concerns: none")


if __name__ == "__main__":
    main()
