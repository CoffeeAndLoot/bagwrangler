"""Draws images/logo.png: a leather bag with a gold lasso round it, for CurseForge and the README.

Original art, drawn from shapes; no game art. Run from the repo root: python tools/make_logo.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

SIZE = 400
SS = 4  # supersample, then shrink for smooth edges
S = SIZE * SS

BG = (34, 24, 16)
LEATHER = (122, 74, 38)
LEATHER_DARK = (88, 52, 26)
FLAP = (104, 62, 31)
GOLD = (214, 166, 64)
GOLD_DARK = (150, 110, 38)
STITCH = (232, 196, 120)


def s(v):
    return int(v * SS)


def dashed_rect(d, box, colour, dash=10, gap=8, width=3):
    x0, y0, x1, y1 = box
    for (ax, ay, bx, by) in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
        length = math.hypot(bx - ax, by - ay)
        t = 0.0
        while t < length:
            e = min(t + dash, length)
            d.line([(ax + (bx - ax) * t / length, ay + (by - ay) * t / length),
                    (ax + (bx - ax) * e / length, ay + (by - ay) * e / length)], fill=colour, width=s(width))
            t = e + gap


def main():
    img = Image.new("RGB", (S, S), BG)
    d = ImageDraw.Draw(img)

    # Bronze frame.
    d.rounded_rectangle([s(10), s(10), S - s(10), S - s(10)], radius=s(36), outline=GOLD_DARK, width=s(8))

    # Bag body, handle and flap.
    d.arc([s(150), s(88), s(250), s(188)], 180, 360, fill=LEATHER_DARK, width=s(16))
    d.rounded_rectangle([s(108), s(140), s(292), s(318)], radius=s(34), fill=LEATHER, outline=LEATHER_DARK,
                        width=s(6))
    dashed_rect(d, (s(124), s(156), s(276), s(302)), STITCH, dash=s(10), gap=s(8), width=3)
    d.rounded_rectangle([s(108), s(140), s(292), s(214)], radius=s(30), fill=FLAP, outline=LEATHER_DARK,
                        width=s(6))
    d.rounded_rectangle([s(186), s(196), s(214), s(232)], radius=s(6), fill=GOLD, outline=GOLD_DARK, width=s(3))

    # The lasso: a tilted loop round the bag, the rope running off to the top right.
    loop = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ld = ImageDraw.Draw(loop)
    ld.ellipse([s(62), s(196), s(338), s(300)], outline=GOLD, width=s(11))
    ld.ellipse([s(62), s(196), s(338), s(300)], outline=GOLD_DARK, width=s(3))
    loop = loop.rotate(-12, center=(S / 2, s(248)), resample=Image.BICUBIC)
    img.paste(loop, (0, 0), loop)
    d = ImageDraw.Draw(img)
    # The rope, a gentle curve from the knot up and out of the frame's top right.
    knot = (330, 262)
    rope = [(knot[0] + 40 * t ** 0.6 + 10 * t, knot[1] - 200 * t) for t in (i / 20 for i in range(21))]
    d.line([(s(x), s(y)) for x, y in rope], fill=GOLD, width=s(11), joint="curve")
    d.ellipse([s(knot[0] - 13), s(knot[1] - 13), s(knot[0] + 13), s(knot[1] + 13)], fill=GOLD,
              outline=GOLD_DARK, width=s(3))  # the honda knot

    out = Path("images/logo.png")
    out.parent.mkdir(exist_ok=True)
    img.resize((SIZE, SIZE), Image.LANCZOS).save(out)
    print(f"wrote {out}")


if __name__ == "__main__":
    main()
