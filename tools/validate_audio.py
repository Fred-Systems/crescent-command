import wave
import os
import sys
import struct

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUDIO = os.path.join(ROOT, "game", "assets", "audio")

MUSIC = {
    "menu_theme.wav": (22.0, 26.0),
    "battle_theme.wav": (30.0, 34.0),
    "victory.wav": (7.0, 9.0),
    "defeat.wav": (7.0, 9.0),
    "ambience.wav": (14.0, 18.0),
}
SFX = [
    "ui_click.wav", "ui_hover.wav", "launch.wav", "build.wav",
    "explosion.wav", "hit.wav", "laser.wav", "missile.wav",
    "emp.wav", "shield.wav", "alert.wav", "resource.wav",
]
ALL = list(MUSIC) + SFX
MAX_TOTAL = 12 * 1024 * 1024
MIN_PEAK = 1000


def check(name):
    path = os.path.join(AUDIO, name)
    assert os.path.isfile(path), "missing: " + name
    with wave.open(path, "rb") as w:
        assert w.getnchannels() == 1, name + ": not mono"
        assert w.getsampwidth() == 2, name + ": not 16-bit"
        assert w.getframerate() == SR, name + ": wrong sample rate"
        frames = w.readframes(w.getnframes())
    assert len(frames) == w.getnframes() * 2, name + ": truncated data"
    samples = struct.unpack("<%dh" % (len(frames) // 2), frames)
    peak = max(abs(v) for v in samples)
    assert peak > MIN_PEAK, name + ": silent (peak %d)" % peak
    duration = len(samples) / SR
    if name in MUSIC:
        lo, hi = MUSIC[name]
        assert lo <= duration <= hi, name + ": duration %.2f outside %.1f-%.1f" % (duration, lo, hi)
    else:
        assert duration <= 1.5, name + ": SFX too long (%.2f s)" % duration
    return len(frames) + 44, duration, peak


def main():
    total = 0
    for name in ALL:
        size, duration, peak = check(name)
        total += size
        print("%-20s %6.2f s  peak %5d  %8d bytes" % (name, duration, peak, size))
    assert total < MAX_TOTAL, "total %d bytes exceeds 12 MB" % total
    print("PASS: %d files, %d bytes (%.2f MB), all checks valid" % (len(ALL), total, total / (1024.0 * 1024.0)))


if __name__ == "__main__":
    try:
        main()
    except AssertionError as exc:
        print("FAIL: " + str(exc))
        sys.exit(1)
