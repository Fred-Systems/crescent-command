from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[1] / "game" / "assets" / "art" / "launcher"
OUT.mkdir(parents=True, exist_ok=True)


def hex_points(cx, cy, radius):
    return [(cx + radius * __import__("math").cos(__import__("math").pi / 3 * i + __import__("math").pi / 6),
             cy + radius * __import__("math").sin(__import__("math").pi / 3 * i + __import__("math").pi / 6)) for i in range(6)]


def emblem(size, fg, bg, monochrome=False):
    s = size * 4
    img = Image.new("RGBA", (s, s), bg)
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.polygon(hex_points(s / 2, s / 2, s * 0.40), fill=(*fg[:3], 30))
    glow = glow.filter(ImageFilter.GaussianBlur(s * 0.035))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    d.polygon(hex_points(s / 2, s / 2, s * 0.38), outline=(*fg[:3], 235), width=int(s * 0.018))
    outer = s * 0.29
    inner = s * 0.19
    cx, cy = s / 2, s / 2
    d.ellipse([cx - outer, cy - outer, cx + outer, cy + outer], fill=(*fg[:3], 245))
    d.ellipse([cx - inner + s * 0.055, cy - inner - s * 0.01, cx + inner + s * 0.055, cy + inner - s * 0.01], fill=bg)
    if not monochrome:
        d.ellipse([cx + s * 0.30, cy - s * 0.29, cx + s * 0.36, cy - s * 0.23], fill=(255, 190, 80, 255))
        d.ellipse([cx - s * 0.36, cy + s * 0.25, cx - s * 0.30, cy + s * 0.31], fill=(120, 220, 255, 255))
    return img.resize((size, size), Image.LANCZOS)


CYAN = (110, 220, 255, 255)
DARK = (9, 17, 30, 255)
WHITE = (255, 255, 255, 255)

emblem(192, CYAN, DARK).save(OUT / "icon_main_192.png")
emblem(432, CYAN, (0, 0, 0, 0)).save(OUT / "icon_foreground_432.png")
emblem(432, (70, 150, 210, 255), DARK, True).save(OUT / "icon_background_432.png")
emblem(432, WHITE, (0, 0, 0, 0), True).save(OUT / "icon_monochrome_432.png")
print("wrote 4 launcher icons")
