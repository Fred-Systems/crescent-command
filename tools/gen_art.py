from pathlib import Path
import math
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "game" / "assets" / "art"
BUILD = ART / "buildings"
SS = 2

STEEL_D = (16, 25, 38, 255)
STEEL = (46, 64, 84, 255)
STEEL_L = (104, 138, 162, 255)
STEEL_H = (176, 208, 224, 255)
TEAL = (66, 214, 202, 255)
CYAN = (112, 224, 255, 255)
AMBER = (255, 178, 72, 255)
ORANGE = (255, 116, 52, 255)
RED = (255, 86, 74, 255)
VIOLET = (178, 130, 255, 255)
MAGENTA = (255, 108, 196, 255)
WHITE = (238, 250, 255, 255)
DARK = (6, 12, 22, 255)
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_COND = "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf"
FONT_MONO = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"


class Pen:
    def __init__(self, image):
        self.image = image
        self.d = ImageDraw.Draw(image)

    def p(self, pts):
        return [(int(round(x * SS)), int(round(y * SS))) for x, y in pts]

    def box(self, b):
        return tuple(int(round(v * SS)) for v in b)

    def poly(self, pts, fill=None, outline=None, width=1):
        self.d.polygon(self.p(pts), fill=fill, outline=outline, width=max(1, int(round(width * SS))))

    def line(self, pts, fill, width=1):
        self.d.line(self.p(pts), fill=fill, width=max(1, int(round(width * SS))), joint="curve")

    def ellipse(self, b, fill=None, outline=None, width=1):
        self.d.ellipse(self.box(b), fill=fill, outline=outline, width=max(1, int(round(width * SS))))

    def arc(self, b, a0, a1, fill, width=1):
        self.d.arc(self.box(b), a0, a1, fill=fill, width=max(1, int(round(width * SS))))

    def rr(self, b, r, fill=None, outline=None, width=1):
        self.d.rounded_rectangle(self.box(b), radius=int(round(r * SS)), fill=fill, outline=outline, width=max(1, int(round(width * SS))))

    def rect(self, b, fill=None, outline=None, width=1):
        self.d.rectangle(self.box(b), fill=fill, outline=outline, width=max(1, int(round(width * SS))))

    def point(self, x, y, fill):
        self.d.point((int(round(x * SS)), int(round(y * SS))), fill=fill)

    def text(self, xy, text, font, fill, stroke_width=0, stroke_fill=None):
        self.d.text((int(round(xy[0] * SS)), int(round(xy[1] * SS))), text, font=font, fill=fill, stroke_width=int(round(stroke_width * SS)), stroke_fill=stroke_fill)


def font(path, size):
    try:
        return ImageFont.truetype(path, int(round(size * SS)))
    except OSError:
        return ImageFont.load_default(size=int(round(size * SS)))


def alpha(c, a):
    return (c[0], c[1], c[2], a)


def shade(c, f):
    r = (min(255, max(0, int(c[0] * f))), min(255, max(0, int(c[1] * f))), min(255, max(0, int(c[2] * f))))
    return r + ((c[3],) if len(c) == 4 else (255,))


def canvas(w, h):
    im = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    return im, Pen(im)


def glow_canvas(w, h):
    return canvas(w, h)


def add_glow(base, layer, blur=3.0, strength=1.0):
    if strength != 1.0:
        a = layer.getchannel("A").point(lambda v: int(v * strength))
        layer = layer.copy()
        layer.putalpha(a)
    base.alpha_composite(layer.filter(ImageFilter.GaussianBlur(blur * SS)))


def finalize(im, w, h):
    return im.resize((w, h), Image.Resampling.LANCZOS)


def save(im, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, "PNG", optimize=True)


def hexa(cx, cy, rx, ry, rot=0.0):
    return [(cx + rx * math.cos(rot + i * math.pi / 3), cy + ry * math.sin(rot + i * math.pi / 3)) for i in range(6)]


def ng(cx, cy, rx, ry, n, rot=-math.pi / 2):
    return [(cx + rx * math.cos(rot + i * 2 * math.pi / n), cy + ry * math.sin(rot + i * 2 * math.pi / n)) for i in range(n)]


def starpts(cx, cy, r1, r2, n, rot=-math.pi / 2):
    pts = []
    for i in range(n * 2):
        r = r1 if i % 2 == 0 else r2
        a = rot + i * math.pi / n
        pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def orb(p, g, cx, cy, r, color, core=WHITE):
    g.ellipse((cx - r * 1.5, cy - r * 1.5, cx + r * 1.5, cy + r * 1.5), fill=alpha(color, 120))
    p.ellipse((cx - r, cy - r, cx + r, cy + r), fill=alpha(color, 170))
    p.ellipse((cx - r * 0.66, cy - r * 0.66, cx + r * 0.66, cy + r * 0.66), fill=alpha(color, 230))
    p.ellipse((cx - r * 0.34, cy - r * 0.34, cx + r * 0.34, cy + r * 0.34), fill=core)


def noise(size, seed, amp=16):
    rnd = random.Random(seed)
    w, h = size
    data = bytes(max(0, min(255, 128 + rnd.randint(-amp, amp))) for _ in range(w * h))
    return Image.frombytes("L", size, data)


def texture(base, seed, tint, strength=34, amp=20):
    w, h = base.size
    n = noise((w, h), seed, amp)
    a = n.point(lambda v: int(max(0, min(strength, (v - 128) * strength // 40 + strength // 2))))
    layer = Image.new("RGBA", (w, h), alpha(tint, 255))
    layer.putalpha(a)
    base.alpha_composite(layer)


def build_base(p, g, accent, sec, rx=30, ry=13, cy=65, sides=6):
    g.ellipse((48 - rx - 8, cy - ry - 4, 48 + rx + 8, cy + ry + 10), fill=alpha(accent, 70))
    p.ellipse((48 - rx - 9, cy + ry - 4, 48 + rx + 9, cy + ry + 19), fill=(2, 6, 12, 150))
    rot = math.pi / sides if sides % 2 == 0 else -math.pi / 2
    outer = ng(48, cy, rx, ry, sides, rot)
    p.poly(outer, fill=(24, 36, 50, 255), outline=(92, 122, 144, 255), width=1.3)
    inner = ng(48, cy - 1, rx - 4, ry - 3, sides, rot)
    p.poly(inner, fill=(38, 56, 74, 255), outline=alpha(accent, 190), width=0.9)
    p.line(list(outer[:2]), fill=alpha(STEEL_H, 200), width=0.9)
    for vx, vy in outer:
        p.ellipse((vx - 1.5, vy - 1.5, vx + 1.5, vy + 1.5), fill=alpha(sec, 230))


def b_hq(p, g, a, s, v):
    build_base(p, g, a, s, 33, 14, 67, 6)
    for j, (cy, rx, ry) in enumerate(((57, 27, 12), (44, 22, 10), (32, 16, 8))):
        pts = hexa(48, cy, rx, ry)
        p.poly([(x, y + 6) for x, y in pts], fill=(14, 24, 36, 255))
        p.poly(pts, fill=(50, 70, 90, 255) if j < 2 else (66, 90, 110, 255), outline=(122, 158, 182, 255), width=1.3)
        for k in range(6):
            qx, qy = pts[k]
            p.line([(qx, qy), (qx, qy + 5)], fill=(18, 30, 44, 255), width=2)
            p.ellipse((qx - 1.3, qy - 1.3, qx + 1.3, qy + 1.3), fill=alpha(s, 235))
        p.line([pts[4], pts[5], pts[0]], fill=alpha(STEEL_H, 210), width=0.9)
        p.ellipse((43, cy + 2, 53, cy + 7), fill=alpha(a, 220))
    g.ellipse((36, 8, 60, 36), fill=alpha(s, 150))
    p.poly([(48, 7), (55, 20), (48, 31), (41, 20)], fill=(214, 244, 252, 255), outline=alpha(a, 255), width=1.3)
    p.poly([(48, 11), (52, 20), (48, 27), (44, 20)], fill=alpha(s, 220))
    p.line([(48, 31), (48, 41)], fill=alpha(a, 230), width=1.6)
    for dx in (-23, 23):
        p.poly([(48 + dx - 4, 53), (48 + dx, 38), (48 + dx + 4, 53), (48 + dx, 59)], fill=(72, 98, 118, 255), outline=alpha(a, 200), width=0.9)
        g.ellipse((48 + dx - 3, 35, 48 + dx + 3, 42), fill=alpha(a, 220))


def b_command_relay(p, g, a, s, v):
    build_base(p, g, a, s, 27, 12, 66, 6)
    p.poly([(38, 59), (38, 38), (42, 31), (54, 31), (58, 38), (58, 59)], fill=(44, 64, 84, 255), outline=(108, 144, 168, 255), width=1.1)
    p.line([(42, 40), (54, 40)], fill=alpha(a, 200), width=1)
    p.line([(48, 31), (48, 12)], fill=(126, 158, 180, 255), width=2.2)
    p.ellipse((35, 9, 61, 27), fill=(56, 82, 104, 255), outline=alpha(a, 235), width=1.4)
    p.ellipse((39, 12, 57, 24), fill=(20, 40, 56, 255), outline=alpha(s, 230), width=1)
    p.line([(48, 12), (48, 24)], fill=alpha(s, 180), width=0.8)
    for off in (-11, 11):
        p.line([(48 + off, 34), (48 + off * 1.7, 19)], fill=(96, 128, 150, 255), width=1.3)
        g.ellipse((48 + off * 1.7 - 2.5, 16, 48 + off * 1.7 + 2.5, 22), fill=alpha(s, 220))
    g.ellipse((32, 6, 64, 30), fill=alpha(a, 110))
    for i in range(3):
        p.arc((24 + i * 4, 14 + i * 3, 72 - i * 4, 50 - i * 3), 210, 330, fill=alpha(a, 130 - i * 25), width=0.8)


def b_solar_array(p, g, a, s, v):
    build_base(p, g, a, s, 24, 10, 66, 8)
    p.poly([(43, 62), (43, 40), (53, 40), (53, 62)], fill=(54, 74, 94, 255), outline=(116, 148, 170, 255), width=1.1)
    g.ellipse((30, 22, 66, 52), fill=alpha(s, 100))
    for side in (-1, 1):
        for row in range(2):
            y = 28 + row * 13
            pts = [(48 + side * 8, y + 5), (48 + side * 25, y - 3), (48 + side * 29, y + 6), (48 + side * 12, y + 14)]
            p.poly(pts, fill=(20, 48, 72, 255), outline=alpha(s, 220), width=1)
            for t in (0.33, 0.66):
                x0 = pts[0][0] + (pts[1][0] - pts[0][0]) * t
                y0 = pts[0][1] + (pts[1][1] - pts[0][1]) * t
                x1 = pts[3][0] + (pts[2][0] - pts[3][0]) * t
                y1 = pts[3][1] + (pts[2][1] - pts[3][1]) * t
                p.line([(x0, y0), (x1, y1)], fill=alpha(CYAN, 150), width=0.7)
            p.line([pts[0], pts[1]], fill=alpha(STEEL_H, 200), width=0.9)
            g.poly(pts, fill=alpha(s, 45))
    p.line([(48, 40), (48, 24)], fill=(130, 160, 182, 255), width=1.6)
    orb(p, g, 48, 21, 4, a, WHITE)


def b_fusion_core(p, g, a, s, v):
    build_base(p, g, a, s, 31, 13, 68, 8)
    g.ellipse((16, 22, 80, 70), fill=alpha(a, 130))
    p.ellipse((18, 25, 78, 69), fill=(28, 42, 58, 255), outline=(112, 146, 170, 255), width=1.5)
    p.ellipse((25, 31, 71, 63), fill=(10, 22, 36, 255), outline=alpha(a, 210), width=1.2)
    for i in range(10):
        ang = i * math.pi / 5
        cx = 48 + 25 * math.cos(ang)
        cy = 47 + 15 * math.sin(ang)
        p.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=(70, 96, 118, 255), outline=alpha(s, 220), width=0.8)
    p.arc((30, 35, 66, 61), 200, 340, fill=alpha(s, 220), width=1.2)
    p.arc((30, 35, 66, 61), 20, 160, fill=alpha(a, 200), width=1.2)
    orb(p, g, 48, 47, 10, a, WHITE)
    for ang in (0.6, 2.5, 4.4):
        p.line([(48 + 12 * math.cos(ang), 47 + 8 * math.sin(ang)), (48 + 20 * math.cos(ang), 47 + 13 * math.sin(ang))], fill=alpha(s, 200), width=1.4)


def b_rtg_generator(p, g, a, s, v):
    build_base(p, g, a, s, 28, 12, 67, 8)
    for dx in (-17, 17):
        p.poly([(48 + dx - 7, 52), (48 + dx + 7, 52), (48 + dx + 5, 30), (48 + dx - 5, 30)], fill=(52, 70, 88, 255), outline=(112, 142, 164, 255), width=1.1)
        for k in range(3):
            y = 34 + k * 6
            p.line([(48 + dx - 5, y), (48 + dx + 5, y)], fill=alpha(ORANGE, 190 - k * 25), width=1.2)
            g.line([(48 + dx - 5, y), (48 + dx + 5, y)], fill=alpha(ORANGE, 100), width=1.2)
    p.rr((35, 22, 61, 58), 5, fill=(38, 54, 72, 255), outline=(120, 152, 174, 255), width=1.3)
    p.rr((39, 26, 57, 54), 3, fill=(22, 36, 52, 255), outline=alpha(a, 200), width=1)
    for k in range(4):
        p.line([(40, 29 + k * 6), (56, 29 + k * 6)], fill=alpha(AMBER, 160), width=0.9)
    g.ellipse((38, 24, 58, 44), fill=alpha(a, 110))
    orb(p, g, 48, 20, 5, a, WHITE)
    p.line([(30, 50), (66, 50)], fill=(96, 124, 146, 255), width=1)


def b_regolith_harvester(p, g, a, s, v):
    build_base(p, g, a, s, 29, 12, 68, 8)
    p.poly([(30, 58), (55, 58), (60, 46), (36, 46)], fill=(58, 66, 68, 255), outline=(140, 148, 140, 255), width=1.2)
    p.line([(52, 48), (73, 33)], fill=(108, 128, 140, 255), width=3)
    p.line([(52, 52), (73, 37)], fill=(58, 78, 92, 255), width=2)
    g.ellipse((16, 26, 48, 58), fill=alpha(a, 100))
    p.ellipse((16, 26, 48, 58), fill=(34, 42, 48, 255), outline=(128, 140, 142, 255), width=1.4)
    p.ellipse((21, 31, 43, 53), fill=(18, 26, 32, 255), outline=alpha(a, 180), width=0.9)
    for i in range(10):
        ang = i * math.pi / 5
        bx = 32 + 16 * math.cos(ang)
        by = 42 + 16 * math.sin(ang)
        p.poly([(bx - 2, by - 2), (bx + 3 * math.cos(ang + 1.4), by + 3 * math.sin(ang + 1.4)), (bx + 2, by + 2)], fill=(150, 160, 160, 255))
    for k in range(3):
        p.rr((52 + k * 4, 47 - k * 4, 60 + k * 4, 53 - k * 4), 1, fill=alpha(a, 200))
    orb(p, g, 38, 42, 4, s, WHITE)


def b_helium_pump(p, g, a, s, v):
    build_base(p, g, a, s, 25, 11, 67, 8)
    for dx, top in ((-15, 28), (0, 20), (15, 30)):
        p.rr((44 + dx - 6, top, 44 + dx + 6, 58), 5, fill=(48, 68, 86, 255), outline=(116, 150, 174, 255), width=1.2)
        p.ellipse((44 + dx - 6, top - 3, 44 + dx + 6, top + 3), fill=(76, 104, 126, 255), outline=(150, 184, 204, 255), width=0.8)
        p.line([(44 + dx - 4, 40), (44 + dx + 4, 40)], fill=alpha(a, 210), width=1)
        g.ellipse((44 + dx - 4, 36, 44 + dx + 4, 44), fill=alpha(a, 100))
    p.line([(29, 35), (68, 35)], fill=(96, 126, 148, 255), width=1.4)
    p.line([(29, 50), (68, 50)], fill=(80, 108, 130, 255), width=1.2)
    p.line([(48, 20), (48, 10)], fill=(130, 160, 182, 255), width=1.6)
    g.ellipse((44, 6, 52, 14), fill=alpha(s, 200))
    orb(p, g, 48, 10, 3, s, WHITE)


def b_cable_node(p, g, a, s, v):
    build_base(p, g, a, s, 19, 9, 66, 8)
    for i in range(6):
        ang = i * math.pi / 3
        x0, y0 = 48 + 12 * math.cos(ang), 58 + 6 * math.sin(ang)
        x1, y1 = 48 + 38 * math.cos(ang), 58 + 16 * math.sin(ang)
        p.line([(x0, y0), (x1, y1)], fill=(30, 44, 60, 255), width=3)
        p.line([(x0, y0), (x1, y1)], fill=alpha(a, 170), width=0.8)
        p.ellipse((x1 - 3, y1 - 2, x1 + 3, y1 + 2), fill=alpha(s, 220))
    p.poly(hexa(48, 52, 14, 7), fill=(50, 72, 92, 255), outline=(122, 158, 182, 255), width=1.2)
    p.poly(hexa(48, 49, 9, 4.5), fill=(20, 38, 54, 255), outline=alpha(a, 230), width=1)
    p.line([(43, 49), (53, 49)], fill=alpha(s, 230), width=1)
    p.line([(48, 45), (48, 53)], fill=alpha(s, 230), width=1)
    g.ellipse((36, 40, 60, 58), fill=alpha(a, 110))


def b_microwave_relay(p, g, a, s, v):
    build_base(p, g, a, s, 20, 9, 67, 6)
    p.poly([(43, 61), (45, 25), (51, 25), (53, 61)], fill=(54, 74, 94, 255), outline=(118, 150, 174, 255), width=1.1)
    for k in range(5):
        p.line([(44.5, 32 + k * 6), (51.5, 32 + k * 6)], fill=(88, 118, 142, 255), width=0.7)
    p.line([(48, 25), (48, 11)], fill=(130, 162, 184, 255), width=1.4)
    p.arc((31, 8, 65, 32), 15, 165, fill=(72, 96, 118, 255), width=2)
    p.arc((31, 8, 65, 32), 15, 165, fill=alpha(s, 210), width=0.8)
    p.line([(48, 20), (48, 10)], fill=alpha(s, 220), width=0.8)
    g.ellipse((32, 8, 64, 34), fill=alpha(s, 110))
    for dx in (-13, 13):
        p.rr((48 + dx - 3, 44, 48 + dx + 3, 56), 2, fill=(44, 62, 80, 255), outline=alpha(a, 200), width=0.8)
        g.ellipse((48 + dx - 2, 42, 48 + dx + 2, 46), fill=alpha(a, 200))
    orb(p, g, 48, 9, 3, RED, WHITE)


def b_pulse_turret(p, g, a, s, v):
    build_base(p, g, a, s, 28, 12, 67, 8)
    p.ellipse((30, 43, 66, 61), fill=(42, 58, 76, 255), outline=(112, 146, 170, 255), width=1.3)
    p.poly([(35, 50), (43, 38), (58, 34), (64, 42), (56, 54), (40, 56)], fill=(60, 82, 102, 255), outline=(132, 166, 190, 255), width=1.3)
    for off in (-3.5, 3.5):
        p.line([(52, 40 + off), (79, 28 + off)], fill=(38, 54, 70, 255), width=4)
        p.line([(52, 40 + off), (79, 28 + off)], fill=(120, 152, 176, 255), width=1.2)
        g.line([(74, 29 + off), (82, 26 + off)], fill=alpha(s, 220), width=2)
    p.ellipse((74, 25, 83, 34), fill=alpha(s, 170))
    p.poly([(34, 46), (40, 45), (39, 53), (33, 52)], fill=(70, 92, 112, 255), outline=alpha(a, 200), width=0.8)
    g.ellipse((30, 42, 46, 56), fill=alpha(a, 100))


def b_laser_battery(p, g, a, s, v):
    build_base(p, g, a, s, 27, 11, 67, 6)
    for dx in (-14, 0, 14):
        p.poly([(44 + dx - 5, 56), (44 + dx + 5, 56), (44 + dx + 4, 24), (44 + dx - 4, 24)], fill=(46, 66, 86, 255), outline=(118, 152, 176, 255), width=1.1)
        for k in range(3):
            y = 31 + k * 8
            p.line([(44 + dx - 4, y), (44 + dx + 4, y)], fill=alpha(s, 190), width=1.1)
            g.line([(44 + dx - 4, y), (44 + dx + 4, y)], fill=alpha(s, 90), width=1.1)
        p.ellipse((44 + dx - 5, 21, 44 + dx + 5, 27), fill=(150, 184, 204, 255), outline=alpha(a, 230), width=0.9)
    p.line([(30, 25), (66, 25)], fill=(96, 126, 148, 255), width=1.2)
    p.poly([(44, 18), (52, 18), (50, 24), (46, 24)], fill=(200, 234, 246, 255), outline=alpha(a, 240), width=0.8)
    g.ellipse((39, 12, 57, 30), fill=alpha(a, 140))
    orb(p, g, 48, 18, 4, a, WHITE)


def b_point_defense(p, g, a, s, v):
    build_base(p, g, a, s, 22, 10, 68, 8)
    p.ellipse((33, 51, 63, 63), fill=(56, 74, 92, 255), outline=(126, 158, 180, 255), width=1.2)
    p.poly([(38, 53), (42, 43), (56, 42), (61, 51)], fill=(64, 86, 106, 255), outline=(140, 174, 196, 255), width=1.1)
    for dx in (-3, 0, 3):
        p.line([(49, 45), (72, 34 + dx * 1.4)], fill=(34, 48, 64, 255), width=2)
        p.line([(49, 45), (72, 34 + dx * 1.4)], fill=alpha(a, 200), width=0.7)
    p.ellipse((68, 29, 77, 39), fill=(96, 126, 148, 255), outline=alpha(s, 220), width=0.9)
    g.ellipse((67, 28, 78, 40), fill=alpha(s, 130))
    p.arc((36, 30, 60, 50), 200, 340, fill=alpha(a, 200), width=1)
    orb(p, g, 48, 40, 3, a, WHITE)


def b_shield_dome(p, g, a, s, v):
    build_base(p, g, a, s, 30, 13, 68, 8)
    layer = Image.new("RGBA", (96 * SS, 96 * SS), (0, 0, 0, 0))
    lp = Pen(layer)
    lp.poly([(20, 60), (20, 44)] + [(48 + 28 * math.cos(t), 60 - 36 * math.sin(t)) for t in [math.pi * i / 12 for i in range(13)]] + [(76, 44), (76, 60)], fill=alpha(s, 60))
    p.image.alpha_composite(layer)
    p.arc((19, 23, 77, 63), 180, 360, fill=alpha(s, 235), width=1.6)
    for i in range(1, 5):
        rx = 28 * i / 5
        ry = 36 * i / 5
        p.arc((48 - rx, 60 - ry, 48 + rx, 60 + ry), 180, 360, fill=alpha(s, 90), width=0.7)
    for ang in (210, 240, 270, 300, 330):
        rad = math.radians(ang)
        x = 48 + 28 * math.cos(rad)
        y = 60 - 36 * math.sin(-rad)
        p.line([(48, 60), (x, y)], fill=alpha(s, 70), width=0.6)
    g.ellipse((18, 22, 78, 64), fill=alpha(s, 90))
    orb(p, g, 48, 58, 6, a, WHITE)
    p.arc((17, 21, 79, 65), 185, 355, fill=alpha(a, 170), width=0.7)


def b_mortar_emplacement(p, g, a, s, v):
    build_base(p, g, a, s, 32, 13, 69, 8)
    p.poly([(24, 62), (70, 62), (66, 51), (28, 51)], fill=(52, 60, 62, 255), outline=(120, 132, 132, 255), width=1.2)
    for x in range(28, 68, 6):
        p.line([(x, 52), (x + 2, 61)], fill=(24, 32, 36, 255), width=1)
    p.poly([(33, 52), (39, 36), (57, 22), (63, 27), (50, 44), (43, 54)], fill=(62, 74, 80, 255), outline=(140, 152, 150, 255), width=1.3)
    p.line([(55, 25), (62, 21)], fill=alpha(s, 230), width=3)
    g.ellipse((56, 18, 66, 27), fill=alpha(s, 150))
    p.ellipse((58, 19, 65, 25), fill=alpha(a, 210))
    for dx in (-10, 10):
        p.rr((43 + dx - 4, 46, 43 + dx + 4, 53), 1, fill=alpha(a, 180))
    p.line([(28, 59), (68, 59)], fill=alpha(a, 190), width=0.9)


def b_railgun(p, g, a, s, v):
    build_base(p, g, a, s, 26, 11, 68, 6)
    p.poly([(36, 60), (58, 60), (54, 46), (40, 46)], fill=(48, 66, 84, 255), outline=(118, 150, 174, 255), width=1.2)
    p.line([(42, 50), (76, 20)], fill=(28, 42, 58, 255), width=5)
    p.line([(52, 55), (83, 27)], fill=(28, 42, 58, 255), width=5)
    p.line([(42, 50), (76, 20)], fill=(126, 158, 182, 255), width=1.2)
    p.line([(52, 55), (83, 27)], fill=(126, 158, 182, 255), width=1.2)
    for t in (0.25, 0.5, 0.75):
        x1 = 42 + (76 - 42) * t
        y1 = 50 + (20 - 50) * t
        x2 = 52 + (83 - 52) * t
        y2 = 55 + (27 - 55) * t
        p.line([(x1, y1), (x2, y2)], fill=alpha(a, 220), width=1.5)
        g.line([(x1, y1), (x2, y2)], fill=alpha(a, 110), width=1.5)
    g.line([(73, 23), (85, 17)], fill=alpha(s, 230), width=2)
    p.poly([(31, 51), (39, 48), (37, 58), (29, 55)], fill=(66, 90, 110, 255), outline=alpha(s, 200), width=0.8)
    orb(p, g, 48, 52, 4, s, WHITE)


def b_siege_launcher(p, g, a, s, v):
    build_base(p, g, a, s, 33, 14, 69, 8)
    p.poly([(22, 63), (72, 63), (68, 49), (26, 49)], fill=(54, 60, 64, 255), outline=(126, 136, 136, 255), width=1.3)
    p.poly([(31, 51), (37, 30), (61, 22), (67, 28), (55, 49)], fill=(62, 72, 78, 255), outline=(140, 152, 152, 255), width=1.3)
    for k in range(3):
        ox = 35 + k * 10
        oy = 30 - k * 3
        p.poly([(ox, oy + 10), (ox + 3, oy - 6), (ox + 6, oy - 12), (ox + 9, oy - 5), (ox + 9, oy + 10)], fill=(88, 104, 112, 255), outline=alpha(a, 220), width=0.9)
        g.ellipse((ox + 1, oy - 14, ox + 8, oy - 6), fill=alpha(a, 180))
    for x in (26, 34, 60, 68):
        p.rr((x - 2, 52, x + 2, 59), 1, fill=alpha(ORANGE, 200))
    g.ellipse((20, 16, 74, 50), fill=alpha(a, 90))


def b_missile_silo(p, g, a, s, v):
    build_base(p, g, a, s, 29, 13, 68, 8)
    p.poly(ng(48, 61, 28, 13, 8), fill=(48, 62, 76, 255), outline=(116, 146, 168, 255), width=1.3)
    p.poly(ng(48, 58, 23, 10, 8), fill=(18, 30, 44, 255), outline=alpha(a, 220), width=1.1)
    for dx in (-10, 0, 10):
        p.poly([(44 + dx, 57), (44 + dx - 3, 42), (44 + dx, 34), (44 + dx + 3, 42), (44 + dx + 3, 57)], fill=(104, 128, 144, 255), outline=(170, 200, 216, 255), width=0.9)
        p.poly([(44 + dx - 3, 43), (44 + dx, 40), (44 + dx + 3, 43), (44 + dx + 3, 47), (44 + dx - 3, 47)], fill=alpha(a, 200))
        g.ellipse((41 + dx, 30, 47 + dx, 37), fill=alpha(a, 180))
    for i in range(8):
        ang = i * math.pi / 4
        x = 48 + 27 * math.cos(ang)
        y = 61 + 12 * math.sin(ang)
        p.ellipse((x - 1.5, y - 1.3, x + 1.5, y + 1.3), fill=alpha(s, 230))
    g.ellipse((22, 32, 74, 62), fill=alpha(a, 90))


def b_radar_array(p, g, a, s, v):
    build_base(p, g, a, s, 24, 11, 68, 8)
    p.poly([(43, 62), (45, 44), (51, 44), (53, 62)], fill=(52, 72, 92, 255), outline=(120, 152, 176, 255), width=1.1)
    p.ellipse((20, 14, 76, 50), fill=(64, 90, 112, 255), outline=(140, 176, 198, 255), width=1.6)
    p.ellipse((25, 19, 71, 45), fill=(18, 40, 58, 255), outline=alpha(s, 220), width=1)
    for i in range(8):
        ang = i * math.pi / 4
        p.line([(48, 32), (48 + 22 * math.cos(ang), 32 + 13 * math.sin(ang))], fill=alpha(s, 110), width=0.6)
    p.line([(48, 32), (64, 16)], fill=(130, 162, 184, 255), width=1.2)
    g.ellipse((61, 13, 69, 21), fill=alpha(a, 200))
    orb(p, g, 65, 17, 3, a, WHITE)
    g.ellipse((18, 12, 78, 52), fill=alpha(s, 70))
    p.arc((12, 10, 84, 56), 200, 335, fill=alpha(a, 150), width=0.8)


def b_repair_bay(p, g, a, s, v):
    build_base(p, g, a, s, 33, 14, 69, 6)
    p.poly([(20, 61), (20, 44), (28, 29), (68, 29), (76, 44), (76, 61)], fill=(50, 68, 86, 255), outline=(124, 156, 180, 255), width=1.4)
    p.poly([(27, 58), (27, 45), (33, 34), (63, 34), (69, 45), (69, 58)], fill=(24, 38, 54, 255), outline=alpha(a, 210), width=1)
    p.line([(48, 34), (48, 58)], fill=(92, 122, 144, 255), width=1.2)
    for i in range(3):
        p.line([(27 + i * 14, 37), (27 + i * 14, 56)], fill=alpha(s, 90), width=0.7)
    p.line([(43, 44), (53, 44)], fill=alpha(a, 240), width=3)
    p.line([(48, 39), (48, 49)], fill=alpha(a, 240), width=3)
    g.ellipse((39, 35, 57, 53), fill=alpha(a, 150))
    for dx in (-24, 24):
        p.line([(48 + dx, 46), (48 + dx * 0.7, 30)], fill=(112, 144, 166, 255), width=2)
        p.ellipse((48 + dx * 0.7 - 3, 27, 48 + dx * 0.7 + 3, 33), fill=alpha(s, 220))
        g.ellipse((48 + dx * 0.7 - 4, 26, 48 + dx * 0.7 + 4, 34), fill=alpha(s, 110))


def b_research_lab(p, g, a, s, v):
    build_base(p, g, a, s, 29, 12, 68, 8)
    layer = Image.new("RGBA", (96 * SS, 96 * SS), (0, 0, 0, 0))
    lp = Pen(layer)
    lp.poly([(21, 60), (21, 45)] + [(48 + 27 * math.cos(t), 60 - 35 * math.sin(t)) for t in [math.pi * i / 12 for i in range(13)]] + [(75, 45), (75, 60)], fill=alpha(VIOLET, 55))
    p.image.alpha_composite(layer)
    p.arc((20, 24, 76, 61), 180, 360, fill=alpha(VIOLET, 220), width=1.4)
    for i in range(1, 6):
        x = 21 + i * 9
        y = 60 - 35 * math.sin(math.acos(max(-1, min(1, (48 - x) / 27))))
        p.line([(x, y), (x, 60)], fill=alpha(s, 90), width=0.6)
    p.line([(27, 47), (48, 26), (69, 47)], fill=alpha(s, 110), width=0.7)
    p.line([(35, 34), (48, 26), (61, 34)], fill=alpha(s, 110), width=0.7)
    p.line([(48, 26), (48, 10)], fill=(130, 162, 184, 255), width=1.4)
    p.line([(48, 10), (54, 7)], fill=alpha(a, 220), width=1)
    g.ellipse((44, 4, 58, 16), fill=alpha(a, 150))
    orb(p, g, 48, 52, 6, VIOLET, WHITE)


def b_emp_node(p, g, a, s, v):
    build_base(p, g, a, s, 24, 10, 68, 8)
    p.poly([(43, 61), (45, 24), (51, 24), (53, 61)], fill=(48, 68, 88, 255), outline=(120, 154, 178, 255), width=1.1)
    for k in range(4):
        y = 28 + k * 8
        p.ellipse((35 - k, y - 3, 61 + k, y + 4), fill=None, outline=alpha(s, 210 - k * 15), width=1.6)
        g.ellipse((35 - k, y - 3, 61 + k, y + 4), fill=None, outline=alpha(s, 90), width=1.6)
    g.ellipse((38, 8, 58, 30), fill=alpha(s, 160))
    orb(p, g, 48, 19, 7, CYAN, WHITE)
    for pts in (((48, 12), (37, 4), (43, 12), (31, 6)), ((48, 12), (60, 3), (54, 12), (66, 7))):
        p.line(pts, fill=alpha(WHITE, 200), width=0.9)
        g.line(pts, fill=alpha(CYAN, 180), width=0.9)
    p.line([(33, 58), (63, 58)], fill=alpha(a, 200), width=1)


def b_decoy_beacon(p, g, a, s, v):
    build_base(p, g, a, s, 20, 9, 69, 8)
    p.poly([(44, 64), (45, 28), (51, 28), (52, 64)], fill=(50, 68, 86, 255), outline=(120, 152, 176, 255), width=1.1)
    for k in range(4):
        p.line([(45, 38 + k * 7), (51, 41 + k * 7)], fill=alpha(ORANGE, 180), width=0.9)
    p.poly(hexa(48, 22, 10, 5), fill=alpha(s, 90), outline=alpha(s, 180), width=0.9)
    p.poly(hexa(48, 17, 7, 3.5), fill=alpha(s, 70), outline=alpha(a, 180), width=0.8)
    p.line([(48, 17), (48, 10)], fill=alpha(s, 170), width=0.8)
    g.ellipse((39, 7, 57, 27), fill=alpha(a, 180))
    orb(p, g, 48, 13, 5, a, WHITE)
    for dx in (-12, 12):
        p.line([(48 + dx, 60), (48 + dx, 52)], fill=(84, 112, 134, 255), width=1.2)
        g.ellipse((48 + dx - 2, 50, 48 + dx + 2, 54), fill=alpha(s, 180))


def b_phase_spire(p, g, a, s, v):
    build_base(p, g, a, s, 22, 10, 69, 6)
    p.poly([(48, 8), (56, 30), (53, 58), (43, 58), (40, 30)], fill=(58, 54, 100, 255), outline=(150, 136, 210, 255), width=1.4)
    p.poly([(48, 8), (48, 58), (43, 58), (40, 30)], fill=(86, 76, 140, 255))
    p.line([(48, 8), (48, 58)], fill=alpha(s, 200), width=0.9)
    for k, y in enumerate((28, 40, 52)):
        p.ellipse((38 - k, y - 3, 58 + k, y + 4), fill=None, outline=alpha(VIOLET, 190), width=1.2)
        g.ellipse((38 - k, y - 3, 58 + k, y + 4), fill=None, outline=alpha(VIOLET, 90), width=1.2)
    g.ellipse((38, 4, 58, 26), fill=alpha(VIOLET, 150))
    orb(p, g, 48, 13, 5, VIOLET, WHITE)
    for dx, dy in ((-19, 30), (20, 36), (-16, 49), (17, 22)):
        p.poly([(48 + dx, dy - 3), (48 + dx + 3, dy), (48 + dx, dy + 3), (48 + dx - 3, dy)], fill=alpha(VIOLET, 190), outline=alpha(s, 160), width=0.6)
        g.ellipse((48 + dx - 3, dy - 3, 48 + dx + 3, dy + 3), fill=alpha(VIOLET, 110))


def b_jump_gate(p, g, a, s, v):
    build_base(p, g, a, s, 33, 13, 72, 8)
    for dx in (-26, 26):
        p.poly([(48 + dx - 5, 66), (48 + dx - 4, 25), (48 + dx + 4, 25), (48 + dx + 5, 66)], fill=(50, 68, 88, 255), outline=(124, 156, 180, 255), width=1.1)
        g.line([(48 + dx, 26), (48 + dx, 64)], fill=alpha(a, 90), width=1.5)
    layer = Image.new("RGBA", (96 * SS, 96 * SS), (0, 0, 0, 0))
    lp = Pen(layer)
    lp.ellipse((27, 16, 69, 65), fill=alpha(s, 70))
    p.image.alpha_composite(layer)
    p.ellipse((27, 16, 69, 65), fill=None, outline=(140, 172, 196, 255), width=3)
    p.ellipse((30, 19, 66, 62), fill=None, outline=alpha(a, 230), width=1.3)
    p.ellipse((33, 22, 63, 59), fill=None, outline=alpha(s, 150), width=0.9)
    for i in range(6):
        p.arc((33 + i, 22 + i, 63 - i, 59 - i), 40 + i * 20, 110 + i * 20, fill=alpha(VIOLET, 120), width=0.8)
    g.ellipse((24, 13, 72, 68), fill=alpha(s, 100))
    orb(p, g, 48, 41, 5, a, WHITE)


BUILDING_KINDS = {
    "hq": (b_hq, TEAL, AMBER),
    "command_relay": (b_command_relay, CYAN, TEAL),
    "solar_array": (b_solar_array, CYAN, TEAL),
    "fusion_core": (b_fusion_core, AMBER, CYAN),
    "rtg_generator": (b_rtg_generator, ORANGE, AMBER),
    "regolith_harvester": (b_regolith_harvester, AMBER, STEEL_L),
    "helium_pump": (b_helium_pump, TEAL, CYAN),
    "cable_node": (b_cable_node, TEAL, CYAN),
    "microwave_relay": (b_microwave_relay, RED, CYAN),
    "pulse_turret": (b_pulse_turret, TEAL, CYAN),
    "laser_battery": (b_laser_battery, CYAN, AMBER),
    "point_defense": (b_point_defense, AMBER, TEAL),
    "shield_dome": (b_shield_dome, CYAN, TEAL),
    "mortar_emplacement": (b_mortar_emplacement, AMBER, ORANGE),
    "railgun": (b_railgun, CYAN, TEAL),
    "siege_launcher": (b_siege_launcher, ORANGE, AMBER),
    "missile_silo": (b_missile_silo, AMBER, CYAN),
    "radar_array": (b_radar_array, CYAN, TEAL),
    "repair_bay": (b_repair_bay, AMBER, TEAL),
    "research_lab": (b_research_lab, VIOLET, TEAL),
    "emp_node": (b_emp_node, CYAN, WHITE),
    "decoy_beacon": (b_decoy_beacon, AMBER, CYAN),
    "phase_spire": (b_phase_spire, VIOLET, CYAN),
    "jump_gate": (b_jump_gate, CYAN, VIOLET),
}


def make_building(bid):
    fn, a, s = BUILDING_KINDS[bid]
    im, p = canvas(96, 96)
    gm, gp = glow_canvas(96, 96)
    seed = sum(ord(c) * (i + 3) for i, c in enumerate(bid))
    fn(p, gp, a, s, seed)
    add_glow(im, gm, 3.2, 0.95)
    return finalize(im, 96, 96)


TERRAIN = {
    "plain": ((38, 48, 62), (92, 116, 138), TEAL),
    "ore": ((43, 49, 57), (104, 116, 130), AMBER),
    "crater": ((28, 35, 46), (80, 96, 116), STEEL_L),
    "ridge": ((42, 49, 60), (104, 122, 142), STEEL_L),
    "ice": ((52, 82, 104), (138, 196, 222), CYAN),
    "lava": ((42, 33, 36), (110, 80, 78), ORANGE),
    "industrial": ((39, 52, 63), (96, 124, 144), TEAL),
    "ruins": ((46, 46, 51), (112, 108, 106), AMBER),
}


def make_terrain(kind):
    base_col, rim, accent = TERRAIN[kind]
    w, h = 96, 84
    im, p = canvas(w, h)
    gm, gp = glow_canvas(w, h)
    mask = Image.new("L", (w * SS, h * SS), 0)
    ImageDraw.Draw(mask).polygon(Pen(im).p(hexa(48, 42, 48, 42)), fill=255)
    p.poly(hexa(48, 42, 48, 42), fill=base_col)
    texture(im, len(kind) * 977 + 13, shade(base_col, 1.6), 30, 22)
    rnd = random.Random(len(kind) * 311)
    if kind == "plain":
        for _ in range(26):
            x, y = rnd.uniform(8, 88), rnd.uniform(10, 74)
            r = rnd.uniform(0.6, 2.6)
            p.ellipse((x - r, y - r * 0.5, x + r, y + r * 0.5), fill=alpha(shade(base_col, 1.25), 150))
            p.ellipse((x - r, y + r * 0.3, x + r, y + r * 0.9), fill=alpha((8, 14, 24), 130))
        for _ in range(4):
            x, y = rnd.uniform(14, 82), rnd.uniform(14, 70)
            p.arc((x - 9, y - 5, x + 9, y + 5), 195, 350, fill=alpha(rim, 90), width=0.7)
    elif kind == "ore":
        for _ in range(16):
            x, y = rnd.uniform(12, 84), rnd.uniform(12, 72)
            r = rnd.uniform(1.5, 4)
            p.ellipse((x - r * 1.6, y - r * 0.7, x + r * 1.6, y + r * 0.7), fill=(20, 24, 30, 200))
            gp.ellipse((x - r, y - r, x + r, y + r), fill=alpha(AMBER, 130))
            p.poly([(x, y - r * 1.8), (x + r * 0.8, y), (x, y + r * 1.2), (x - r * 0.8, y)], fill=alpha(AMBER, 235), outline=alpha(WHITE, 180), width=0.6)
            p.line([(x, y - r * 1.8), (x, y + r * 1.2)], fill=alpha(WHITE, 180), width=0.6)
        p.line([(12, 58), (36, 52), (52, 56), (76, 46)], fill=alpha(AMBER, 110), width=0.9)
    elif kind == "crater":
        p.ellipse((17, 20, 79, 68), fill=(16, 22, 32, 255), outline=alpha(rim, 180), width=1.2)
        p.ellipse((25, 27, 71, 61), fill=(10, 16, 26, 255), outline=alpha(STEEL, 220), width=1)
        p.arc((16, 19, 80, 69), 185, 355, fill=alpha(STEEL_H, 190), width=1.4)
        for i in range(14):
            ang = rnd.uniform(math.pi, 2 * math.pi)
            x = 48 + 27 * math.cos(ang)
            y = 44 + 21 * math.sin(ang)
            p.line([(x, y), (x + 3 * math.cos(ang), y + 3 * math.sin(ang))], fill=alpha(rim, 110), width=0.8)
        p.ellipse((37, 36, 59, 53), fill=(6, 10, 18, 255))
    elif kind == "ridge":
        for k, (pts, shade_f) in enumerate((( [(4, 58), (24, 24), (38, 46), (52, 14), (70, 44), (88, 22), (94, 58)], 1.0), ([(4, 68), (22, 44), (36, 60), (56, 34), (74, 60), (92, 44), (94, 72)], 0.75))):
            p.poly(pts + [(94, 84), (2, 84)], fill=alpha(shade(base_col, shade_f), 255))
            p.line(pts, fill=alpha(rim, 170), width=1.2)
            for x, y in pts[1:-1]:
                p.line([(x, y), (x + 5, y + 9)], fill=alpha((10, 16, 26), 180), width=1)
                gp.ellipse((x - 2, y - 2, x + 2, y + 2), fill=alpha(rim, 100))
        for _ in range(10):
            x, y = rnd.uniform(10, 86), rnd.uniform(58, 78)
            p.line([(x, y), (x + rnd.uniform(-6, 6), y + rnd.uniform(2, 6))], fill=alpha(STEEL, 160), width=0.8)
    elif kind == "ice":
        for _ in range(9):
            x, y = rnd.uniform(12, 84), rnd.uniform(10, 74)
            r = rnd.uniform(5, 14)
            p.poly(ng(x, y, r, r * 0.7, 5, rnd.uniform(0, 3)), fill=alpha((92, 148, 180), 120), outline=alpha((176, 224, 244), 130), width=0.7)
        for _ in range(12):
            x, y = rnd.uniform(12, 84), rnd.uniform(12, 72)
            p.line([(x - 7, y - 4), (x, y + 2), (x + 8, y - 3)], fill=alpha((198, 238, 252), 150), width=0.7)
            gp.line([(x - 7, y - 4), (x, y + 2), (x + 8, y - 3)], fill=alpha(CYAN, 80), width=0.7)
        p.arc((8, 8, 88, 76), 200, 320, fill=alpha(WHITE, 90), width=1)
    elif kind == "lava":
        for _ in range(9):
            x, y = rnd.uniform(12, 84), rnd.uniform(12, 72)
            r = rnd.uniform(5, 15)
            p.poly(ng(x, y, r, r * 0.6, 6, rnd.uniform(0, 3)), fill=(22, 16, 20, 230), outline=alpha((96, 62, 54), 160), width=0.8)
        for _ in range(11):
            x, y = rnd.uniform(10, 86), rnd.uniform(10, 74)
            pts = [(x - 9, y - 3), (x - 3, y + 2), (x + 2, y - 2), (x + 9, y + 3)]
            gp.line(pts, fill=alpha(ORANGE, 200), width=2)
            p.line(pts, fill=alpha((255, 152, 60), 235), width=1)
            p.line(pts[1:3], fill=alpha(WHITE, 210), width=0.6)
        gp.ellipse((8, 10, 88, 76), fill=alpha(ORANGE, 45))
    elif kind == "industrial":
        for yy in (16, 34, 52, 70):
            p.line([(6, yy), (90, yy)], fill=(20, 30, 40, 220), width=1.4)
            p.line([(6, yy - 2), (90, yy - 2)], fill=alpha(rim, 110), width=0.7)
        for xx in range(10, 90, 16):
            p.line([(xx, 8), (xx, 76)], fill=(22, 32, 42, 200), width=1.2)
        for xx in (18, 50, 78):
            for yy in (26, 60):
                p.rr((xx - 5, yy - 3, xx + 5, yy + 3), 1, fill=(30, 44, 56, 255), outline=alpha(TEAL, 200), width=0.8)
                gp.ellipse((xx - 3, yy - 2, xx + 3, yy + 2), fill=alpha(TEAL, 150))
                p.line([(xx - 3, yy), (xx + 3, yy)], fill=alpha(CYAN, 200), width=0.6)
        p.line([(8, 46), (88, 46)], fill=alpha(AMBER, 160), width=1.2)
    elif kind == "ruins":
        for _ in range(10):
            x, y = rnd.uniform(10, 84), rnd.uniform(12, 72)
            w2, h2 = rnd.uniform(6, 18), rnd.uniform(4, 10)
            p.poly([(x, y), (x + w2, y - h2 * 0.3), (x + w2 * 0.8, y + h2), (x - w2 * 0.1, y + h2 * 0.8)], fill=(64, 64, 62, 230), outline=(112, 108, 102, 180), width=0.8)
            p.line([(x, y), (x + w2 * 0.8, y + h2 * 0.4)], fill=(30, 30, 32, 180), width=0.7)
        for _ in range(7):
            x, y = rnd.uniform(12, 84), rnd.uniform(14, 70)
            p.line([(x - 4, y), (x + 5, y - 3)], fill=(140, 96, 64, 180), width=1.2)
            gp.ellipse((x - 1, y - 1, x + 1, y + 1), fill=alpha(AMBER, 120))
        p.arc((20, 26, 76, 62), 200, 310, fill=alpha(AMBER, 90), width=0.8)
    add_glow(im, gm, 3.5, 0.9)
    inner = hexa(48, 42, 45, 39)
    p.line(list(inner[:4]), fill=alpha(rim, 130), width=0.9)
    p.line(list(inner[3:] + inner[:1]), fill=alpha((6, 12, 20), 170), width=1.1)
    p.line([hexa(48, 42, 48, 42)[5], hexa(48, 42, 48, 42)[0], hexa(48, 42, 48, 42)[1]], fill=alpha(accent, 150), width=0.8)
    final = finalize(im, w, h)
    final.putalpha(ImageChops.multiply(final.getchannel("A"), finalize(mask, w, h)))
    return final


def projectile_common(bg=None):
    im, p = canvas(64, 64)
    gm, gp = glow_canvas(64, 64)
    return im, p, gm, gp


def make_projectile(kind):
    im, p, gm, gp = projectile_common()
    if kind == "bolt":
        gp.line([(10, 32), (52, 32)], fill=alpha(CYAN, 210), width=7)
        p.poly([(8, 32), (30, 25), (58, 32), (30, 39)], fill=alpha(CYAN, 170), outline=alpha(WHITE, 200), width=0.8)
        p.poly([(20, 32), (38, 29), (55, 32), (38, 35)], fill=alpha(WHITE, 255))
        for y, x in ((22, 18), (43, 24), (19, 38), (46, 44)):
            p.line([(x, y), (x + 5, y)], fill=alpha(CYAN, 180), width=0.8)
        orb(p, gp, 54, 32, 3, CYAN, WHITE)
    elif kind == "shell":
        gp.ellipse((12, 18, 56, 46), fill=alpha(ORANGE, 140))
        p.poly([(14, 28), (38, 26), (46, 20), (54, 32), (46, 44), (38, 38), (14, 36)], fill=(92, 108, 122, 255), outline=(170, 196, 212, 255), width=1.1)
        p.poly([(42, 24), (54, 32), (42, 40), (46, 32)], fill=alpha(AMBER, 240))
        p.line([(20, 28), (20, 36)], fill=(30, 42, 56, 255), width=1.4)
        p.line([(28, 27), (28, 37)], fill=(30, 42, 56, 255), width=1.4)
        p.line([(14, 22), (26, 22)], fill=alpha(CYAN, 160), width=0.8)
    elif kind == "missile":
        gp.line([(4, 34), (26, 34)], fill=alpha(ORANGE, 200), width=6)
        p.poly([(12, 32), (30, 23), (48, 30), (56, 32), (48, 34), (30, 41)], fill=(78, 104, 126, 255), outline=(154, 188, 210, 255), width=1.1)
        p.poly([(46, 29), (56, 32), (46, 35)], fill=alpha(AMBER, 230))
        p.poly([(12, 32), (24, 26), (20, 32), (24, 38)], fill=alpha(ORANGE, 220))
        p.poly([(18, 30), (8, 20), (16, 32), (8, 44), (18, 34)], fill=(110, 138, 158, 255), outline=alpha(CYAN, 180), width=0.7)
        orb(p, gp, 10, 32, 4, ORANGE, WHITE)
    elif kind == "plasma":
        gp.ellipse((12, 12, 52, 52), fill=alpha(MAGENTA, 170))
        p.ellipse((16, 16, 48, 48), fill=alpha(MAGENTA, 150))
        p.ellipse((20, 20, 44, 44), fill=alpha(VIOLET, 180))
        p.ellipse((24, 24, 40, 40), fill=alpha(CYAN, 220))
        p.ellipse((28, 28, 36, 36), fill=WHITE)
        for i in range(6):
            ang = i * math.pi / 3
            p.arc((10 + i * 2, 10 + i * 2, 54 - i * 2, 54 - i * 2), int(math.degrees(ang)) + 10, int(math.degrees(ang)) + 55, fill=alpha(CYAN, 190), width=0.8)
        for x, y in ((9, 22), (55, 40), (20, 60), (48, 8)):
            orb(p, gp, x, y, 1.6, MAGENTA, WHITE)
    elif kind == "emp":
        for r, a_ in ((22, 220), (16, 170), (10, 120)):
            gp.ellipse((32 - r, 32 - r, 32 + r, 32 + r), fill=None, outline=alpha(CYAN, a_), width=2.4)
            p.ellipse((32 - r, 32 - r, 32 + r, 32 + r), fill=None, outline=alpha(CYAN, a_), width=1.2)
        for i in range(8):
            ang = i * math.pi / 4
            x1, y1 = 32 + 12 * math.cos(ang), 32 + 12 * math.sin(ang)
            x2, y2 = 32 + 21 * math.cos(ang + 0.15), 32 + 21 * math.sin(ang + 0.15)
            p.line([(x1, y1), (x1 + (x2 - x1) * 0.5, y1 - 3), (x2, y2)], fill=alpha(WHITE, 200), width=0.9)
            gp.line([(x1, y1), (x2, y2)], fill=alpha(CYAN, 180), width=0.9)
        p.ellipse((27, 27, 37, 37), fill=alpha(CYAN, 90), outline=alpha(WHITE, 200), width=0.8)
    elif kind == "probe":
        gp.ellipse((16, 18, 48, 46), fill=alpha(CYAN, 110))
        p.poly([(32, 14), (46, 30), (40, 46), (24, 46), (18, 30)], fill=(58, 84, 106, 255), outline=(142, 178, 202, 255), width=1.1)
        p.poly([(32, 20), (41, 31), (36, 41), (28, 41), (23, 31)], fill=(24, 44, 62, 255), outline=alpha(TEAL, 210), width=0.9)
        orb(p, gp, 32, 31, 6, CYAN, WHITE)
        for dx in (-16, 16):
            p.line([(32 + dx * 0.55, 30), (32 + dx, 20)], fill=(120, 154, 178, 255), width=1)
            orb(p, gp, 32 + dx, 19, 2, CYAN, WHITE)
        p.line([(28, 46), (25, 54), (39, 54), (36, 46)], fill=(90, 120, 144, 255), width=1)
    elif kind == "nova":
        gp.ellipse((8, 8, 56, 56), fill=alpha(ORANGE, 150))
        for i in range(12):
            ang = i * math.pi / 6
            r1 = 10 if i % 2 == 0 else 8
            r2 = 30 if i % 2 == 0 else 20
            p.poly([(32 + r1 * math.cos(ang - 0.1), 32 + r1 * math.sin(ang - 0.1)), (32 + r2 * math.cos(ang), 32 + r2 * math.sin(ang)), (32 + r1 * math.cos(ang + 0.1), 32 + r1 * math.sin(ang + 0.1))], fill=alpha(AMBER if i % 2 else WHITE, 220))
        p.ellipse((19, 19, 45, 45), fill=alpha(ORANGE, 230))
        p.ellipse((24, 24, 40, 40), fill=alpha(AMBER, 245))
        orb(p, gp, 32, 32, 6, WHITE, WHITE)
    elif kind == "flak":
        gp.ellipse((10, 10, 54, 54), fill=alpha(AMBER, 110))
        rnd = random.Random(77)
        for i in range(12):
            ang = i * math.pi / 6 + rnd.uniform(-0.2, 0.2)
            r = rnd.uniform(16, 27)
            x, y = 32 + r * math.cos(ang), 32 + r * math.sin(ang)
            orb(p, gp, x, y, rnd.uniform(1.4, 2.8), AMBER if i % 2 else RED, WHITE)
        orb(p, gp, 32, 32, 6, AMBER, WHITE)
        for i in range(6):
            ang = i * math.pi / 3
            p.line([(32 + 8 * math.cos(ang), 32 + 8 * math.sin(ang)), (32 + 14 * math.cos(ang), 32 + 14 * math.sin(ang))], fill=alpha(WHITE, 190), width=0.8)
    add_glow(im, gm, 3.0, 1.0)
    return finalize(im, 64, 64)


def make_pod():
    im, p = canvas(64, 64)
    gm, gp = glow_canvas(64, 64)
    gp.ellipse((16, 40, 48, 60), fill=alpha(ORANGE, 150))
    p.poly([(18, 44), (24, 54), (40, 54), (46, 44)], fill=alpha(ORANGE, 150))
    p.poly([(22, 44), (26, 52), (38, 52), (42, 44)], fill=alpha(AMBER, 200))
    gp.ellipse((14, 12, 50, 46), fill=alpha(TEAL, 110))
    p.poly(hexa(32, 30, 18, 17), fill=(46, 66, 86, 255), outline=(144, 180, 204, 255), width=1.4)
    p.poly(hexa(32, 30, 13, 12), fill=(26, 42, 60, 255), outline=alpha(CYAN, 220), width=1)
    for dx, dy in ((-13, -11), (13, -11), (-16, 6), (16, 6)):
        p.poly([(32 + dx, 30 + dy - 4), (32 + dx + 4, 30 + dy), (32 + dx, 30 + dy + 4), (32 + dx - 4, 30 + dy)], fill=(80, 108, 132, 255), outline=alpha(TEAL, 200), width=0.7)
    p.line([hexa(32, 30, 18, 17)[5], hexa(32, 30, 18, 17)[0], hexa(32, 30, 18, 17)[1]], fill=alpha(STEEL_H, 220), width=1)
    orb(p, gp, 32, 29, 6, CYAN, WHITE)
    p.line([(24, 40), (40, 40)], fill=alpha(AMBER, 220), width=1.2)
    add_glow(im, gm, 3, 1)
    return finalize(im, 64, 64)


def make_icon(kind):
    im, p = canvas(64, 64)
    gm, gp = glow_canvas(64, 64)
    if kind == "flux":
        gp.ellipse((12, 12, 52, 52), fill=alpha(CYAN, 150))
        p.poly([(32, 6), (50, 24), (44, 50), (32, 58), (20, 50), (14, 24)], fill=alpha(CYAN, 170), outline=alpha(WHITE, 230), width=1.2)
        p.poly([(32, 10), (46, 25), (41, 47), (32, 53), (23, 47), (18, 25)], fill=alpha(TEAL, 190))
        p.poly([(32, 10), (32, 53), (23, 47), (18, 25)], fill=alpha(CYAN, 130))
        p.poly([(32, 16), (39, 28), (32, 39), (25, 28)], fill=alpha(WHITE, 230))
        p.line([(32, 6), (32, 16)], fill=alpha(WHITE, 200), width=0.8)
    elif kind == "ore":
        gp.ellipse((12, 32, 52, 58), fill=alpha(AMBER, 130))
        p.poly([(8, 52), (22, 44), (38, 48), (56, 42), (58, 58), (6, 58)], fill=(52, 46, 42, 255), outline=(120, 96, 78, 200), width=1)
        for cx, cy, r in ((22, 34, 11), (36, 28, 14), (47, 37, 9)):
            gp.ellipse((cx - r, cy - r, cx + r, cy + r), fill=alpha(AMBER, 140))
            p.poly([(cx, cy - r), (cx + r * 0.7, cy + 2), (cx + r * 0.4, cy + r), (cx - r * 0.4, cy + r), (cx - r * 0.7, cy + 2)], fill=alpha(ORANGE, 235), outline=alpha(AMBER, 250), width=1)
            p.line([(cx, cy - r), (cx, cy + r)], fill=alpha(WHITE, 190), width=0.8)
    elif kind == "shield":
        gp.ellipse((8, 8, 56, 58), fill=alpha(CYAN, 120))
        p.poly([(32, 5), (54, 15), (53, 38), (32, 59), (11, 38), (10, 15)], fill=alpha(TEAL, 110), outline=alpha(CYAN, 240), width=1.6)
        p.poly([(32, 12), (47, 19), (46, 36), (32, 51), (18, 36), (17, 19)], fill=None, outline=alpha(WHITE, 180), width=0.9)
        p.line([(32, 14), (32, 49)], fill=alpha(CYAN, 150), width=0.8)
        p.line([(19, 25), (45, 25)], fill=alpha(CYAN, 150), width=0.8)
        p.poly([(32, 22), (40, 29), (32, 39), (24, 29)], fill=alpha(WHITE, 210))
    elif kind == "radar":
        gp.arc((8, 14, 56, 50), 200, 340, fill=alpha(CYAN, 180), width=3)
        p.ellipse((12, 13, 52, 45), fill=(48, 78, 102, 255), outline=alpha(CYAN, 230), width=1.4)
        p.ellipse((17, 17, 47, 41), fill=(18, 38, 56, 255), outline=alpha(TEAL, 190), width=0.9)
        p.line([(32, 29), (46, 14)], fill=(120, 158, 184, 255), width=1.2)
        orb(p, gp, 47, 13, 3, AMBER, WHITE)
        p.line([(32, 42), (32, 56)], fill=(120, 158, 184, 255), width=1.6)
        p.line([(22, 58), (42, 58)], fill=(120, 158, 184, 255), width=1.6)
        for r in (10, 18):
            p.arc((32 - r, 29 - r, 32 + r, 29 + r), 210, 330, fill=alpha(TEAL, 150), width=0.7)
    add_glow(im, gm, 2.6, 1)
    return finalize(im, 64, 64)


def draw_tracking(d, x, y, text, f, fill, tracking):
    cx = x
    for ch in text:
        d.text((int(cx * SS), int(y * SS)), ch, font=f, fill=fill)
        cx += d.textlength(ch, font=f) / SS + tracking
    return cx - x


def text_width(d, text, f, tracking):
    return sum(d.textlength(ch, font=f) for ch in text) / SS + tracking * max(0, len(text) - 1)


def make_logo():
    im, p = canvas(1024, 512)
    base = im
    d = ImageDraw.Draw(im)
    glow = Image.new("RGBA", (1024 * SS, 512 * SS), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((48 * SS, 96 * SS, 316 * SS, 400 * SS), fill=alpha(TEAL, 55))
    gd.ellipse((320 * SS, 110 * SS, 1010 * SS, 400 * SS), fill=alpha(CYAN, 32))
    im.alpha_composite(glow.filter(ImageFilter.GaussianBlur(26 * SS)))

    cres = Image.new("L", (1024 * SS, 512 * SS), 0)
    cd = ImageDraw.Draw(cres)
    cd.ellipse((74 * SS, 118 * SS, 298 * SS, 342 * SS), fill=255)
    cd.ellipse((122 * SS, 100 * SS, 346 * SS, 324 * SS), fill=0)
    cres_glow = cres.filter(ImageFilter.MaxFilter(13)).filter(ImageFilter.GaussianBlur(7 * SS))
    gl = Image.new("RGBA", im.size, alpha(TEAL, 255))
    gl.putalpha(cres_glow.point(lambda v: v * 70 // 255))
    im.alpha_composite(gl)
    emblem = Image.new("RGBA", im.size, (0, 0, 0, 0))
    grad = Image.new("RGBA", im.size, (0, 0, 0, 0))
    gp = grad.load()
    for y in range(grad.height):
        t = y / grad.height
        if t < 0.5:
            c = (188, 244, 246)
        else:
            c = (42, 156, 174)
        for x in range(grad.width):
            gp[x, y] = (c[0], c[1], c[2], 255)
    grad.putalpha(cres)
    emblem.alpha_composite(grad)
    base.alpha_composite(emblem)

    ring = hexa(186, 230, 142, 142)
    p.poly(ring, fill=None, outline=alpha(STEEL_L, 210), width=2.4)
    p.poly(hexa(186, 230, 133, 133), fill=None, outline=alpha(AMBER, 190), width=1.2)
    for i in range(6):
        x, y = ring[i]
        p.poly([(x, y - 5), (x + 5, y), (x, y + 5), (x - 5, y)], fill=alpha(CYAN, 220), outline=alpha(WHITE, 180), width=0.8)
    p.poly(starpts(151, 230, 26, 11, 6, -math.pi / 2), fill=alpha(WHITE, 235), outline=alpha(AMBER, 255), width=1.2)
    p.poly(starpts(151, 230, 11, 5, 6, -math.pi / 2), fill=alpha(AMBER, 250))

    f1 = font(FONT_COND, 92)
    f2 = font(FONT_COND, 88)
    fs = font(FONT_MONO, 17)
    tw1 = text_width(d, "CRESCENT", f1, 4.5)
    tw2 = text_width(d, "COMMAND", f2, 4.5)
    x1 = 352 + (1010 - 352 - tw1) / 2
    x2 = 352 + (1010 - 352 - tw2) / 2
    for text, x, y, f in (("CRESCENT", x1, 108, f1), ("COMMAND", x2, 226, f2)):
        mask = Image.new("L", im.size, 0)
        md = ImageDraw.Draw(mask)
        draw_tracking(md, x, y, text, f, 255, 4.5)
        outline = mask.filter(ImageFilter.MaxFilter(9))
        dark = Image.new("RGBA", im.size, (6, 14, 26, 255))
        dark.putalpha(outline.point(lambda v: min(255, v * 235 // 255)))
        base.alpha_composite(dark)
        shadow_mask = Image.new("L", im.size, 0)
        draw_tracking(ImageDraw.Draw(shadow_mask), x + 3, y + 6, text, f, 255, 4.5)
        shadow = Image.new("RGBA", im.size, (0, 0, 0, 255))
        shadow.putalpha(shadow_mask.point(lambda v: v * 130 // 255))
        base.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(4 * SS)))
        tg = Image.new("RGBA", im.size, (0, 0, 0, 0))
        tgp = tg.load()
        for yy in range(tg.height):
            t = (yy - int(y * SS)) / max(1, int(92 * SS))
            if t < 0.38:
                c = (222, 250, 252)
            elif t < 0.7:
                c = (126, 206, 220)
            else:
                c = (46, 132, 160)
            for xx in range(tg.width):
                tgp[xx, yy] = (c[0], c[1], c[2], 255)
        tg.putalpha(mask)
        base.alpha_composite(tg)
        bright = Image.new("L", im.size, 0)
        draw_tracking(ImageDraw.Draw(bright), x, y - 2, text, f, 120, 4.5)
        hl = Image.new("RGBA", im.size, (255, 255, 255, 255))
        hl.putalpha(ImageChops.subtract(bright, mask))
        base.alpha_composite(hl)

    p.line([(360, 330), (1002, 330)], fill=alpha(CYAN, 150), width=1.2)
    p.line([(360, 334), (760, 334)], fill=alpha(AMBER, 235), width=3.4)
    p.poly([(1002, 330), (994, 334), (1002, 338)], fill=alpha(AMBER, 240))
    p.line([(360, 336), (352, 330), (360, 324)], fill=alpha(AMBER, 240), width=2)
    p.line([(356, 362), (1006, 362)], fill=alpha(STEEL_L, 150), width=0.9)
    d.text((int(358 * SS), int(374 * SS)), "TACTICAL COMMAND  /  LUNA SECTOR", font=fs, fill=alpha(TEAL, 220))
    for x in (338, 1024 - 338):
        for y in (92, 420):
            p.poly([(x, y - 7), (x + 7, y), (x, y + 7), (x - 7, y)], fill=alpha(VIOLET, 190), outline=alpha(CYAN, 200), width=0.9)
    return finalize(im, 1024, 512)


def make_space_bg():
    w = h = 1024
    im = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = im.load()
    top, mid, bot = (5, 10, 24), (9, 20, 42), (3, 7, 16)
    for y in range(h):
        t = y / (h - 1)
        if t < 0.5:
            u = t * 2
            c = tuple(int(top[i] + (mid[i] - top[i]) * u) for i in range(3))
        else:
            u = (t - 0.5) * 2
            c = tuple(int(mid[i] + (bot[i] - mid[i]) * u) for i in range(3))
        for x in range(w):
            px[x, y] = (c[0], c[1], c[2], 255)

    neb = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    nd = ImageDraw.Draw(neb)
    rnd = random.Random(20261204)
    colors = ((28, 96, 130), (54, 40, 120), (120, 58, 42), (24, 120, 110), (78, 40, 108))
    for _ in range(44):
        cx, cy = rnd.uniform(0, w), rnd.uniform(0, h)
        r = rnd.uniform(90, 260)
        c = colors[rnd.randrange(len(colors))]
        nd.ellipse((cx - r, cy - r * 0.6, cx + r, cy + r * 0.6), fill=alpha(c, rnd.randint(12, 30)))
    im.alpha_composite(neb.filter(ImageFilter.GaussianBlur(64)))
    neb2 = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    nd2 = ImageDraw.Draw(neb2)
    for _ in range(26):
        cx, cy = rnd.uniform(0, w), rnd.uniform(0, h)
        r = rnd.uniform(30, 110)
        c = colors[rnd.randrange(len(colors))]
        nd2.ellipse((cx - r, cy - r * 0.5, cx + r, cy + r * 0.5), fill=alpha(c, rnd.randint(16, 38)))
    im.alpha_composite(neb2.filter(ImageFilter.GaussianBlur(28)))

    dust = Image.effect_noise((w, h), 14)
    dust_rgb = Image.merge("RGBA", (dust, dust, dust, dust.point(lambda v: 22)))
    im.alpha_composite(dust_rgb)

    stars = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stars)
    halos = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halos)
    star_colors = ((220, 236, 255), (168, 212, 255), (255, 226, 190), (198, 190, 255), (180, 248, 240))

    def place(x, y, r, col, big=False):
        x, y = x % w, y % h
        sd.ellipse((x - r, y - r, x + r, y + r), fill=alpha(col, 255))
        if big:
            hd.ellipse((x - r * 5, y - r * 5, x + r * 5, y + r * 5), fill=alpha(col, 130))
            sd.line([(x - r * 7, y), (x + r * 7, y)], fill=alpha(col, 120), width=1)
            sd.line([(x, y - r * 7), (x, y + r * 7)], fill=alpha(col, 120), width=1)

    for _ in range(1150):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        col = star_colors[rnd.randrange(len(star_colors))]
        b = rnd.random()
        r = 0.5 if b < 0.78 else (1.0 if b < 0.96 else 1.6)
        place(x, y, r, alpha(col, int(120 + 135 * b)))
        if b > 0.96:
            place(x - w, y, r, alpha(col, 200))
            place(x + w, y, r, alpha(col, 200))
            place(x, y - h, r, alpha(col, 200))
            place(x, y + h, r, alpha(col, 200))
    for _ in range(22):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        c = star_colors[rnd.randrange(len(star_colors))]
        for dx in (-w, 0, w):
            for dy in (-h, 0, h):
                place(x + dx, y + dy, 1.9, c, True)
    im.alpha_composite(halos.filter(ImageFilter.GaussianBlur(6)))
    im.alpha_composite(stars)
    return im.convert("RGB")


def main():
    ART.mkdir(parents=True, exist_ok=True)
    BUILD.mkdir(parents=True, exist_ok=True)
    count = 0
    for kind in TERRAIN:
        save(make_terrain(kind), ART / f"terrain_{kind}.png")
        count += 1
    for bid in BUILDING_KINDS:
        save(make_building(bid), BUILD / f"{bid}.png")
        count += 1
    for kind in ("bolt", "shell", "missile", "plasma", "emp", "probe", "nova", "flak"):
        save(make_projectile(kind), ART / f"proj_{kind}.png")
        count += 1
    save(make_pod(), ART / "pod.png")
    count += 1
    for kind in ("flux", "ore", "shield", "radar"):
        save(make_icon(kind), ART / f"icon_{kind}.png")
        count += 1
    save(make_logo(), ART / "logo.png")
    count += 1
    save(make_space_bg(), ART / "space_bg.png")
    count += 1
    total = sum(p.stat().st_size for p in ART.rglob("*.png"))
    print(f"generated {count} PNGs, {total} bytes")


if __name__ == "__main__":
    main()
