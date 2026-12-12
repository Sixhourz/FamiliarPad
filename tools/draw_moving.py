"""Draws the setup guide's Moving pictures into Media/Setup (UI/Setup.lua, Custom page 4; board
SetupFlow screen 5, the author OK'd the picture 12 Dec 12:31 AM CT after seeing ConsolePort's). FamiliarPad's
own art, drawn white for the game to tint: two rings round the left stick seen from above, the outer
for In Combat, the inner for Travel; the part of a ring from forward to the angle each side is tinted
(that way the character keeps facing forward), the rest grey (it turns).

    python tools/draw_moving.py            writes Arc000.tga ... Arc180.tga (every 5 degrees) and Stick.tga
    python tools/draw_moving.py --preview  also /tmp/moving_preview.png

Arc<d> is a ring 64 x 64, radius 26, 6 wide, the arc from -d to +d degrees round the top (0 = none,
180 = the whole ring). The inner ring is the same picture drawn smaller. Stick.tga: a dark disc with
four small arrows, the stick.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "Media" / "Setup"
SIZE, OVER = 64, 8
R, WIDTH = 26, 6


def arc(degrees):
    big = SIZE * OVER
    c = big / 2
    image = Image.new("L", (big, big), 0)
    if degrees > 0:
        d = ImageDraw.Draw(image)
        outer, inner = (R + WIDTH / 2) * OVER, (R - WIDTH / 2) * OVER
        if degrees >= 180:
            d.ellipse((c - outer, c - outer, c + outer, c + outer), fill=255)
        else:
            # (PIL's angles start at 3 o'clock and go clockwise: the top is -90.)
            d.pieslice((c - outer, c - outer, c + outer, c + outer), -90 - degrees, -90 + degrees, fill=255)
        d.ellipse((c - inner, c - inner, c + inner, c + inner), fill=0)
    alpha = image.resize((SIZE, SIZE), Image.LANCZOS)
    out = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def stick():
    big = SIZE * OVER
    c = big / 2
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    d = ImageDraw.Draw(image)
    r = 15 * OVER
    d.ellipse((c - r, c - r, c + r, c + r), fill=(42, 38, 34, 255))
    for turn in range(4):
        a = math.radians(turn * 90)
        points = []
        for x, y in ((0, -11), (4, -5), (-4, -5)):  # (an arrow pointing out, top first)
            px = x * math.cos(a) - y * math.sin(a)
            py = x * math.sin(a) + y * math.cos(a)
            points.append((c + px * OVER, c + py * OVER))
        d.polygon(points, fill=(232, 195, 90, 255))
    return image.resize((SIZE, SIZE), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pictures = {}
    for degrees in range(0, 181, 5):
        pictures[degrees] = arc(degrees)
        pictures[degrees].save(OUT / ("Arc%03d.tga" % degrees), compression=None)
    stick().save(OUT / "Stick.tga", compression=None)
    if "--preview" in sys.argv:
        sheet = Image.new("RGBA", (SIZE * 4, SIZE), (60, 50, 40, 255))
        for n, (combat, travel) in enumerate(((105, 0), (180, 0), (115, 115), (0, 0))):
            tile = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
            for degrees, colour, scale in ((180, (107, 98, 87), 1), (combat, (229, 72, 77), 1),
                                           (180, (107, 98, 87), 0.73), (travel, (70, 201, 90), 0.73)):
                layer = pictures[degrees].resize((int(SIZE * scale),) * 2, Image.LANCZOS)
                solid = Image.new("RGBA", layer.size, colour + (255,))
                solid.putalpha(layer.split()[3])
                tile.alpha_composite(solid, ((SIZE - layer.width) // 2,) * 2)
            tile.alpha_composite(stick())
            sheet.alpha_composite(tile, (n * SIZE, 0))
        sheet.save("/tmp/moving_preview.png")


if __name__ == "__main__":
    main()
