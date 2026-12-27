#!/usr/bin/env python3
"""Redraws the open gate tile in art/tiles.png."""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TILES = os.path.join(ROOT, "art", "tiles.png")
GATE_OPEN = (8, 1)
GATE_CLOSED = (7, 1)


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


def main():
    tiles = Image.open(TILES).convert("RGBA")
    redraw_open_gate(tiles)
    tiles.save(TILES)
    print("wrote", TILES)


if __name__ == "__main__":
    main()
