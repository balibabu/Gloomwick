#!/usr/bin/env python3
"""Redraws the open gate tile and generates the touch button icons."""
import math
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TILES = os.path.join(ROOT, "art", "tiles.png")
ICONS = os.path.join(ROOT, "art", "button_icons.png")
GATE_OPEN = (8, 1)
GATE_CLOSED = (7, 1)

OUTLINE = (42, 42, 58, 255)
GOLD = (240, 192, 64, 255)
GOLD_DARK = (176, 120, 40, 255)
ORANGE = (224, 128, 48, 255)
WHITE = (255, 250, 230, 255)
CYAN = (190, 240, 240, 255)
SKIN = (240, 208, 160, 255)
POLE = (192, 138, 80, 255)
POLE_LIGHT = (224, 176, 120, 255)


def redraw_open_gate(im):
    closed = im.crop((GATE_CLOSED[0] * 16, GATE_CLOSED[1] * 16, GATE_CLOSED[0] * 16 + 16, GATE_CLOSED[1] * 16 + 16))
    tile = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(tile)
    for y in range(16):
        for x in (0, 1, 14, 15):
            tile.putpixel((x, y), closed.getpixel((x, y)))
    bar_cols = [3, 4, 7, 8, 11, 12]
    for y in range(0, 4):
        for x in range(2, 14):
            tile.putpixel((x, y), closed.getpixel((x, y)) if x in bar_cols else (30, 30, 44, 255))
    for x in range(2, 14):
        tile.putpixel((x, 3), (150, 150, 170, 255))
    for y in range(4, 16):
        t = (y - 4) / 11.0
        base = (
            int(232 - 90 * t),
            int(190 - 90 * t),
            int(96 - 40 * t),
            255,
        )
        for x in range(2, 14):
            c = base
            if (x + y) % 2 == 0:
                c = (c[0] - 14, c[1] - 12, c[2] - 6, 255)
            if x in (2, 13):
                c = (c[0] - 50, c[1] - 50, c[2] - 30, 255)
            tile.putpixel((x, y), c)
    for x, y in ((5, 5), (10, 6), (7, 8), (12, 10), (4, 12)):
        tile.putpixel((x, y), (255, 236, 170, 255))
    im.paste(tile, (GATE_OPEN[0] * 16, GATE_OPEN[1] * 16))


def line(d, a, b, color, w=1):
    d.line([a, b], fill=color, width=w)


def icon_pole():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    line(d, (3, 15), (11, 5), OUTLINE, 3)
    line(d, (3, 14), (11, 4), POLE, 2)
    line(d, (4, 13), (10, 6), POLE_LIGHT, 1)
    d.rectangle((10, 1, 13, 4), fill=OUTLINE)
    d.rectangle((11, 2, 12, 3), fill=GOLD)
    for x, y in ((14, 0), (15, 3), (9, 0), (14, 6)):
        im.putpixel((x, y), WHITE)
    for x, y in ((2, 7), (1, 10), (3, 11)):
        im.putpixel((x, y), (200, 200, 220, 255))
    return im


def icon_flare():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for i in range(8):
        a = i * 45
        r = 7 if i % 2 == 0 else 5
        dx, dy = math.cos(math.radians(a)), math.sin(math.radians(a))
        line(d, (8 + dx * 2.2, 8 + dy * 2.2), (8 + dx * r, 8 + dy * r), OUTLINE, 3)
    for i in range(8):
        a = i * 45
        r = 7 if i % 2 == 0 else 5
        dx, dy = math.cos(math.radians(a)), math.sin(math.radians(a))
        col = GOLD if i % 2 == 0 else ORANGE
        line(d, (8 + dx * 2.2, 8 + dy * 2.2), (8 + dx * r, 8 + dy * r), col, 1)
    d.rectangle((6, 6, 9, 9), fill=ORANGE)
    d.rectangle((7, 7, 8, 8), fill=WHITE)
    for x, y in ((0, 8), (15, 8), (8, 0), (8, 15)):
        im.putpixel((x, y), (255, 220, 120, 255))
    return im


def icon_dash():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for base, col in ((1, (120, 170, 180, 255)), (6, (150, 205, 215, 255)), (11, CYAN)):
        for off in (0, 1):
            pts = [(base + off, 3), (base + 3 + off, 8), (base + off, 13)]
            d.line(pts, fill=col, width=1)
    return im


def icon_use():
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    mask = Image.new("L", (16, 16), 0)
    m = ImageDraw.Draw(mask)
    m.rectangle((6, 1, 9, 8), fill=255)
    m.rectangle((4, 6, 13, 12), fill=255)
    m.rectangle((2, 7, 4, 9), fill=255)
    m.rectangle((6, 13, 11, 14), fill=255)
    for p in ((4, 6), (13, 6), (4, 12), (13, 12)):
        mask.putpixel(p, 0)
    outline = mask.filter(ImageFilter.MaxFilter(3))
    px = im.load()
    op = outline.load()
    mp = mask.load()
    for y in range(16):
        for x in range(16):
            if mp[x, y]:
                px[x, y] = SKIN
            elif op[x, y]:
                px[x, y] = OUTLINE
    for x in (10, 11, 12):
        im.putpixel((x, 8), OUTLINE)
        im.putpixel((x, 10), OUTLINE)
        im.putpixel((x, 12), OUTLINE)
    for y in (7, 9, 11):
        im.putpixel((10, y), OUTLINE)
    im.putpixel((7, 2), WHITE)
    return im


def main():
    tiles = Image.open(TILES).convert("RGBA")
    redraw_open_gate(tiles)
    tiles.save(TILES)
    sheet = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    for i, icon in enumerate((icon_pole(), icon_flare(), icon_dash(), icon_use())):
        sheet.paste(icon, (i * 16, 0), icon)
    sheet.save(ICONS)
    print("wrote", TILES, "and", ICONS)


if __name__ == "__main__":
    main()
