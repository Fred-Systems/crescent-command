import wave
import math
import random
import struct
import array
import os

SR = 22050
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "audio")

rng = random.Random(20261204)

PAD_H = [(1, 1.0), (2, 0.52), (3, 0.3), (4, 0.18), (5, 0.11), (6, 0.075), (7, 0.05), (8, 0.035), (9, 0.025), (10, 0.02), (11, 0.014), (12, 0.01)]
ARP_H = [(1, 1.0), (2, 0.45), (3, 0.3), (4, 0.15), (5, 0.12), (6, 0.07), (7, 0.05), (8, 0.03)]
LEAD_H = [(1, 1.0), (2, 0.4), (3, 0.35), (4, 0.22), (5, 0.14), (6, 0.1), (7, 0.06), (8, 0.04), (9, 0.03)]
BASS_H = [(1, 1.0), (2, 0.45), (3, 0.22), (4, 0.12), (5, 0.06), (6, 0.03)]
BRASS_H = [(1, 0.85), (2, 1.0), (3, 0.7), (4, 0.5), (5, 0.35), (6, 0.22), (7, 0.14), (8, 0.1), (9, 0.06), (10, 0.04)]
DRONE_H = [(1, 1.0), (2, 0.35), (3, 0.12), (4, 0.05)]
PULSE_H = [(1, 1.0), (3, 0.6), (5, 0.35), (7, 0.2), (9, 0.12), (11, 0.07)]
BELL_H = [(1, 1.0), (2.76, 0.5), (5.4, 0.3), (8.93, 0.15)]


def make_table(harmonics, size=8192):
    table = [0.0] * size
    for h, a in harmonics:
        w = 2.0 * math.pi * h / size
        for i in range(size):
            table[i] += a * math.sin(w * i)
    peak = max(abs(v) for v in table) or 1.0
    return [v / peak for v in table]


PAD = make_table(PAD_H)
ARP = make_table(ARP_H)
LEAD = make_table(LEAD_H)
BASS = make_table(BASS_H)
BRASS = make_table(BRASS_H)
DRONE = make_table(DRONE_H)
PULSE = make_table(PULSE_H)
BELL = make_table(BELL_H)


def m(midi):
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def adsr_env(n, a, d, s, r):
    a = max(1, int(a * SR))
    d = max(1, int(d * SR))
    r = max(1, int(r * SR))
    hold = max(0, n - a - d - r)
    env = [0.0] * n
    for i in range(n):
        if i < a:
            v = i / a
        elif i < a + d:
            v = 1.0 - (1.0 - s) * (i - a) / d
        elif i < a + d + hold:
            v = s
        else:
            v = s * max(0.0, (n - i) / r)
        env[i] = v
    return env


def exp_env(n, tau, attack=0.0):
    ai = max(1, int(attack * SR)) if attack > 0.0 else 1
    return [min(1.0, i / ai) * math.exp(-i / (tau * SR)) for i in range(n)]


def add_note(buf, start, dur, freq, amp, table, env=None, detune=0.0, vib=0.0, vib_rate=5.0):
    ts = int(start * SR)
    count = int(dur * SR)
    size = len(table)
    inc = freq * size / SR
    if detune:
        inc *= 2.0 ** (detune / 1200.0)
    length = len(buf)
    phase = 0.0
    if vib:
        wobble = 2.0 * math.pi * vib_rate / SR
        for i in range(count):
            pos = ts + i
            if pos >= length:
                break
            phase += inc * (1.0 + vib * math.sin(wobble * i))
            buf[pos] += amp * table[int(phase) % size] * env[i]
        return
    for i in range(count):
        pos = ts + i
        if pos >= length:
            break
        buf[pos] += amp * table[int(phase) % size] * env[i]
        phase += inc


def lowpass(buf, cutoff):
    a = 1.0 - math.exp(-2.0 * math.pi * cutoff / SR)
    y = 0.0
    for i in range(len(buf)):
        y += a * (buf[i] - y)
        buf[i] = y


def highpass(buf, cutoff):
    a = 1.0 / (1.0 + 2.0 * math.pi * cutoff / SR)
    prev_x = 0.0
    prev_y = 0.0
    for i in range(len(buf)):
        x = buf[i]
        prev_y = a * (prev_y + x - prev_x)
        prev_x = x
        buf[i] = prev_y


def lowpass_var(buf, cutoff_at):
    y = 0.0
    for i in range(len(buf)):
        a = 1.0 - math.exp(-2.0 * math.pi * cutoff_at(i) / SR)
        y += a * (buf[i] - y)
        buf[i] = y


def add_delay(buf, delay, feedback, mix):
    d = int(delay * SR)
    if d < 1 or d >= len(buf):
        return
    line = [0.0] * d
    idx = 0
    for i in range(len(buf)):
        delayed = line[idx]
        line[idx] = buf[i] + feedback * delayed
        buf[i] += mix * delayed
        idx += 1
        if idx == d:
            idx = 0


def fade_out(buf, seconds):
    n = int(seconds * SR)
    length = len(buf)
    if n <= 0 or n > length:
        return
    start = length - n
    for i in range(n):
        buf[start + i] *= (n - i) / n


def loopify(buf, n, extra):
    for i in range(extra):
        if n + i < len(buf):
            buf[i] += buf[n + i]
    del buf[n:]


def soft_clip(x):
    return math.tanh(x)


def write_wav(name, buf, target=0.88):
    peak = max(abs(v) for v in buf)
    if peak < 1e-9:
        peak = 1.0
    scale = math.atanh(target) / peak
    pcm = array.array("h", (int(max(-32768, min(32767, 32767.5 * soft_clip(v * scale)))) for v in buf))
    if array.array("h", [1]).tobytes()[0] != 1:
        pcm.byteswap()
    path = os.path.join(OUT, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    return path


def tone_sweep(dur, f0, f1, amp, decay, attack=0.0, harmonics=()):
    count = int(dur * SR)
    out = [0.0] * count
    ai = max(1, int(attack * SR)) if attack > 0.0 else 1
    ratio = f1 / f0 if f0 != 0.0 else 1.0
    phase = 0.0
    for i in range(count):
        f = f0 * (ratio ** (i / count))
        phase += 2.0 * math.pi * f / SR
        env = min(1.0, i / ai) * math.exp(-i / (decay * SR))
        v = math.sin(phase)
        for h, ha in harmonics:
            v += ha * math.sin(phase * h)
        out[i] = amp * env * v
    return out


def noise_burst(dur, amp, decay, cutoff=None, end_cutoff=None, hp=False):
    count = int(dur * SR)
    out = [0.0] * count
    y = 0.0
    prev = 0.0
    for i in range(count):
        x = rng.uniform(-1.0, 1.0)
        if cutoff is not None:
            c = cutoff if end_cutoff is None else cutoff * ((end_cutoff / cutoff) ** (i / count))
            a = 1.0 - math.exp(-2.0 * math.pi * c / SR)
            y += a * (x - y)
            x = y
        if hp:
            h = x - prev
            prev = x
            x = h
        out[i] = amp * math.exp(-i / (decay * SR)) * x
    return out


def mix(dst, src, start=0.0, gain=1.0):
    off = int(start * SR)
    for i, v in enumerate(src):
        pos = off + i
        if pos < len(dst):
            dst[pos] += gain * v


def add_kick(buf, start, amp):
    ts = int(start * SR)
    count = int(0.16 * SR)
    phase = 0.0
    for i in range(count):
        phase += 2.0 * math.pi * (48.0 + 90.0 * math.exp(-i / (0.035 * SR))) / SR
        if ts + i < len(buf):
            buf[ts + i] += amp * math.exp(-i / (0.055 * SR)) * math.sin(phase)


def add_snare(buf, start, amp):
    mix(buf, noise_burst(0.14, amp, 0.045, hp=True), start)
    mix(buf, tone_sweep(0.12, 190.0, 150.0, amp * 0.5, 0.05), start)


def add_hat(buf, start, amp):
    mix(buf, noise_burst(0.04, amp, 0.014, hp=True), start)


def build_menu():
    extra = int(2.0 * SR)
    n = int(24.0 * SR)
    buf = [0.0] * (n + extra)
    chords = [[50, 53, 57, 60], [46, 50, 53, 57], [53, 57, 60, 64], [48, 52, 55, 58]]
    roots = [38, 34, 41, 36]
    arp_pattern = [0, 1, 2, 3, 2, 1, 0, 2]
    for ci, ch in enumerate(chords):
        t0 = ci * 6.0
        pad_env = adsr_env(int(6.6 * SR), 0.9, 1.0, 0.78, 1.4)
        for note in ch:
            add_note(buf, t0, 6.6, m(note), 0.075, PAD, env=pad_env, detune=-4)
            add_note(buf, t0, 6.6, m(note), 0.075, PAD, env=pad_env, detune=4)
        add_note(buf, t0, 6.5, m(roots[ci]), 0.14, BASS, env=adsr_env(int(6.5 * SR), 0.05, 0.4, 0.75, 0.6))
        for b in range(16):
            tone = ch[arp_pattern[b % 8]] + 12
            add_note(buf, t0 + b * 0.375, 0.55, m(tone), 0.085, ARP, env=exp_env(int(0.55 * SR), 0.16, 0.006))
    motif = [(0, 69, 1.5), (2, 72, 1.0), (3, 74, 1.5), (5, 72, 0.75), (6, 69, 1.5), (8, 67, 1.0), (9, 69, 3.0), (16, 74, 1.5), (18, 77, 1.0), (19, 76, 1.5), (21, 74, 1.0), (22, 72, 2.0), (24, 69, 4.0)]
    for beat, note, dur in motif:
        add_note(buf, beat * 0.75, dur, m(note), 0.13, LEAD, env=adsr_env(int(dur * SR), 0.03, 0.25, 0.55, 0.45), vib=0.004, vib_rate=5.2)
    lowpass(buf, 9000.0)
    add_delay(buf, 0.19, 0.28, 0.22)
    add_delay(buf, 0.31, 0.22, 0.14)
    loopify(buf, n, extra)
    return buf


def build_battle():
    extra = int(2.0 * SR)
    n = int(32.0 * SR)
    buf = [0.0] * (n + extra)
    chords = [[52, 55, 59], [48, 52, 55], [55, 59, 62], [50, 54, 57]]
    roots = [40, 36, 43, 38]
    for rep in range(8):
        ci = rep % 4
        ch = chords[ci]
        t0 = rep * 4.0
        for b in range(8):
            st = t0 + b * 0.5
            add_note(buf, st, 0.28, m(roots[ci]), 0.12, BASS, env=exp_env(int(0.28 * SR), 0.09, 0.003))
            add_note(buf, st + 0.25, 0.24, m(roots[ci] + 7), 0.075, BASS, env=exp_env(int(0.24 * SR), 0.07, 0.003))
            if b % 2 == 0:
                for note in ch:
                    add_note(buf, st, 0.3, m(note), 0.055, PULSE, env=exp_env(int(0.3 * SR), 0.11, 0.002))
    riff = [64, 67, 69, 71, 69, 67, 64, 62, 64, 67, 69, 71, 72, 71, 69, 67]
    for rep in range(8):
        for i, note in enumerate(riff):
            add_note(buf, rep * 4.0 + i * 0.25, 0.3, m(note), 0.085, LEAD, env=exp_env(int(0.3 * SR), 0.13, 0.004), vib=0.003)
    for step in range(128):
        st = step * 0.25
        pos = step % 8
        if pos % 2 == 0:
            add_kick(buf, st, 0.2)
        elif pos == 7:
            add_kick(buf, st, 0.09)
        if pos in (2, 6):
            add_snare(buf, st, 0.12)
        add_hat(buf, st, 0.035 if pos % 2 == 0 else 0.022)
    add_delay(buf, 0.25, 0.2, 0.12)
    loopify(buf, n, extra)
    return buf


def build_victory():
    buf = [0.0] * int(8.0 * SR)
    fanfare = [(0.0, 67, 0.45), (0.45, 72, 0.45), (0.9, 76, 0.55), (1.45, 79, 1.3)]
    for t, note, dur in fanfare:
        add_note(buf, t, dur, m(note), 0.14, BRASS, env=adsr_env(int(dur * SR), 0.02, 0.15, 0.7, 0.4))
    for t in (0.0, 1.45, 3.2, 4.8):
        add_kick(buf, t, 0.26)
    for t, note, dur in [(3.2, 72, 2.2), (3.2, 76, 2.2), (3.2, 79, 2.2), (4.8, 84, 2.7)]:
        add_note(buf, t, dur, m(note), 0.11, BRASS, env=adsr_env(int(dur * SR), 0.04, 0.2, 0.72, 0.7))
    for t, note in [(3.0, 79), (4.6, 84)]:
        add_note(buf, t, 1.2, m(note), 0.05, BELL, env=exp_env(int(1.2 * SR), 0.45, 0.01))
    add_delay(buf, 0.17, 0.28, 0.2)
    fade_out(buf, 0.45)
    return buf


def build_defeat():
    buf = [0.0] * int(8.0 * SR)
    chord_env = adsr_env(int(8.0 * SR), 1.2, 1.5, 0.7, 2.0)
    for note in (50, 53, 57, 60):
        add_note(buf, 0, 8.0, m(note), 0.07, PAD, env=chord_env, detune=-4)
        add_note(buf, 0, 8.0, m(note), 0.07, PAD, env=chord_env, detune=4)
    motif = [(0.0, 69, 1.0), (1.15, 67, 1.0), (2.3, 65, 1.0), (3.45, 64, 1.0), (4.6, 62, 1.7)]
    for t, note, dur in motif:
        add_note(buf, t, dur, m(note), 0.13, LEAD, env=adsr_env(int(dur * SR), 0.04, 0.3, 0.6, 0.6), vib=0.003, vib_rate=4.5)
    for note, amp in [(38, 0.16), (45, 0.1)]:
        add_note(buf, 5.2, 2.8, m(note), amp, DRONE, env=adsr_env(int(2.8 * SR), 0.1, 0.4, 0.8, 0.9))
    add_delay(buf, 0.29, 0.3, 0.2)
    fade_out(buf, 0.7)
    return buf


def build_ambience():
    extra = int(2.0 * SR)
    n = int(16.0 * SR)
    buf = [0.0] * (n + extra)
    drone_env = adsr_env(int(18.0 * SR), 2.0, 2.0, 0.85, 2.0)
    for note, amp in [(38, 0.16), (45, 0.11), (50, 0.09)]:
        add_note(buf, 0, 18.0, m(note), amp, DRONE, env=drone_env, detune=-5)
        add_note(buf, 0, 18.0, m(note), amp, DRONE, env=drone_env, detune=5)
    wind = [rng.uniform(-1.0, 1.0) for _ in range(len(buf))]

    def cutoff_at(i):
        return 260.0 + 220.0 * math.sin(2.0 * math.pi * i / (8.0 * SR))

    lowpass_var(wind, cutoff_at)
    highpass(wind, 120.0)
    for i, v in enumerate(wind):
        buf[i] += 0.17 * v
    for t, note in [(2.0, 79), (6.0, 74), (10.0, 81), (14.0, 76)]:
        add_note(buf, t, 3.0, m(note), 0.025, BELL, env=exp_env(int(3.0 * SR), 0.9, 0.4))
    for i in range(len(buf)):
        buf[i] *= 1.0 + 0.12 * math.sin(2.0 * math.pi * i / (8.0 * SR))
    add_delay(buf, 0.37, 0.25, 0.12)
    loopify(buf, n, extra)
    return buf


def sfx_ui_click():
    b = tone_sweep(0.06, 1700.0, 1500.0, 0.5, 0.012, harmonics=[(2, 0.3)])
    mix(b, noise_burst(0.02, 0.25, 0.004, hp=True))
    fade_out(b, 0.008)
    return b


def sfx_ui_hover():
    b = tone_sweep(0.12, 880.0, 900.0, 0.45, 0.03, attack=0.004, harmonics=[(2, 0.25), (3, 0.1)])
    fade_out(b, 0.012)
    return b


def sfx_launch():
    b = noise_burst(0.7, 0.4, 0.55, cutoff=300.0, end_cutoff=3200.0)
    mix(b, tone_sweep(0.7, 130.0, 620.0, 0.3, 0.5, attack=0.03, harmonics=[(2, 0.35), (3, 0.15)]))
    fade_out(b, 0.1)
    return b


def sfx_build():
    b = [0.0] * int(0.6 * SR)
    for t in (0.0, 0.13, 0.26):
        mix(b, noise_burst(0.13, 0.45, 0.035, cutoff=1100.0), t)
        mix(b, tone_sweep(0.13, 190.0, 150.0, 0.3, 0.045), t)
    mix(b, tone_sweep(0.18, 520.0, 700.0, 0.22, 0.07, attack=0.01, harmonics=[(2, 0.3)]), 0.42)
    fade_out(b, 0.03)
    return b


def sfx_explosion():
    b = noise_burst(1.2, 0.9, 0.42, cutoff=5000.0, end_cutoff=120.0)
    mix(b, tone_sweep(0.9, 120.0, 38.0, 0.55, 0.28, harmonics=[(2, 0.25)]))
    add_delay(b, 0.09, 0.3, 0.22)
    add_delay(b, 0.17, 0.2, 0.12)
    fade_out(b, 0.15)
    return b


def sfx_hit():
    b = noise_burst(0.22, 0.6, 0.045, hp=True)
    for f, a in [(620.0, 0.35), (930.0, 0.25), (1480.0, 0.18)]:
        mix(b, tone_sweep(0.18, f, f * 0.9, a, 0.05))
    fade_out(b, 0.02)
    return b


def sfx_laser():
    b = noise_burst(0.4, 0.14, 0.18, hp=True)
    mix(b, tone_sweep(0.4, 2600.0, 300.0, 0.55, 0.16, harmonics=[(2, 0.4), (3, 0.22)]))
    fade_out(b, 0.04)
    return b


def sfx_missile():
    b = noise_burst(0.95, 0.5, 0.5, cutoff=250.0, end_cutoff=2600.0)
    mix(b, noise_burst(0.5, 0.2, 0.3, cutoff=2200.0, end_cutoff=500.0), 0.45)
    mix(b, tone_sweep(0.45, 800.0, 1500.0, 0.22, 0.4, attack=0.05, harmonics=[(2, 0.2)]))
    mix(b, tone_sweep(0.45, 1500.0, 500.0, 0.18, 0.4), 0.45)
    mix(b, tone_sweep(0.9, 180.0, 70.0, 0.18, 0.5))
    fade_out(b, 0.08)
    return b


def sfx_emp():
    b = tone_sweep(0.9, 1400.0, 90.0, 0.4, 0.3, harmonics=[(2, 0.3), (3, 0.15)])
    for i in range(len(b)):
        b[i] *= 1.0 + 0.6 * math.sin(2.0 * math.pi * 38.0 * i / SR)
    mix(b, noise_burst(0.8, 0.25, 0.35, cutoff=1600.0, end_cutoff=200.0))
    add_delay(b, 0.11, 0.35, 0.25)
    fade_out(b, 0.1)
    return b


def sfx_shield():
    b = tone_sweep(0.65, 320.0, 880.0, 0.3, 0.32, attack=0.06, harmonics=[(2, 0.5), (3, 0.3), (5, 0.15), (7, 0.08)])
    mix(b, noise_burst(0.6, 0.1, 0.3, cutoff=3000.0, end_cutoff=6000.0))
    add_delay(b, 0.07, 0.3, 0.2)
    add_delay(b, 0.13, 0.25, 0.14)
    fade_out(b, 0.08)
    return b


def sfx_alert():
    b = [0.0] * int(0.78 * SR)
    for idx, t in enumerate((0.0, 0.18, 0.36, 0.55)):
        f = 880.0 if idx % 2 == 0 else 660.0
        mix(b, tone_sweep(0.15, f, f, 0.42, 0.05, attack=0.004, harmonics=[(2, 0.35), (3, 0.2)]), t)
    fade_out(b, 0.02)
    return b


def sfx_resource():
    b = [0.0] * int(0.45 * SR)
    for t, note in [(0.0, 72), (0.09, 76), (0.18, 79), (0.27, 84)]:
        f = m(note)
        mix(b, tone_sweep(0.25, f, f, 0.3, 0.08, harmonics=[(2.76, 0.35), (5.4, 0.18)]), t)
    fade_out(b, 0.03)
    return b


TRACKS = [
    ("menu_theme.wav", build_menu, 0.9),
    ("battle_theme.wav", build_battle, 0.9),
    ("victory.wav", build_victory, 0.9),
    ("defeat.wav", build_defeat, 0.85),
    ("ambience.wav", build_ambience, 0.7),
    ("ui_click.wav", sfx_ui_click, 0.85),
    ("ui_hover.wav", sfx_ui_hover, 0.85),
    ("launch.wav", sfx_launch, 0.9),
    ("build.wav", sfx_build, 0.9),
    ("explosion.wav", sfx_explosion, 0.92),
    ("hit.wav", sfx_hit, 0.9),
    ("laser.wav", sfx_laser, 0.9),
    ("missile.wav", sfx_missile, 0.9),
    ("emp.wav", sfx_emp, 0.9),
    ("shield.wav", sfx_shield, 0.85),
    ("alert.wav", sfx_alert, 0.88),
    ("resource.wav", sfx_resource, 0.88),
]


def main():
    os.makedirs(OUT, exist_ok=True)
    total = 0
    for name, builder, target in TRACKS:
        path = write_wav(name, builder(), target)
        size = os.path.getsize(path)
        total += size
        print("%-20s %8d bytes" % (name, size))
    print("total %d files, %d bytes" % (len(TRACKS), total))


if __name__ == "__main__":
    main()
