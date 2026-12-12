"""Draws FamiliarPad's crosshair looks into Media/Crosshair as TGA files (Interface › Crosshair,
UI/Crosshair.lua). FamiliarPad's own art, drawn white so the game tints it to the colour picked; each
look has an Edge picture too, a little wider, that the game tints dark and lays under it (Dark Edge).
No game file has a crosshair to reuse (the game's own dot is TempPortraitAlphaMask at 4 x 4).

    python tools/draw_crosshair.py            writes BiggerDot, SmallCross, OpenCircle, DotInCircle,
                                              each one's ...Edge.tga, and ...Icon.tga for those and GameDot
    python tools/draw_crosshair.py --preview  also /tmp/crosshair_preview.png

Every picture is 32 x 32 game units (the game's crosshair frame), drawn at 4 pixels a unit: the
numbers below are in game units, the same as the approved board CrosshairLooks.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "Media" / "Crosshair"
UNITS, PX, OVER = 32, 4, 4
EDGE = 0.6  # the dark edge, each side of the mark (board: stroke + 1.2)


def canvas():
    big = UNITS * PX * OVER
    return Image.new("L", (big, big), 0), big / 2, PX * OVER


def disc(draw, c, k, r):
    draw.ellipse((c - r * k, c - r * k, c + r * k, c + r * k), fill=255)


def ring(image, c, k, r, width):
    mask = Image.new("L", image.size, 0)
    d = ImageDraw.Draw(mask)
    disc(d, c, k, r + width / 2)
    d.ellipse((c - (r - width / 2) * k, c - (r - width / 2) * k, c + (r - width / 2) * k, c + (r - width / 2) * k), fill=0)
    image.paste(255, (0, 0), mask)


def cross(draw, c, k, gap, length, width):
    h = width / 2
    for x0, y0, x1, y1 in ((-h, -length - h, h, -gap), (-h, gap, h, length + h),
                           (-length - h, -h, -gap, h), (gap, -h, length + h, h)):
        draw.rectangle((c + x0 * k, c + y0 * k, c + x1 * k, c + y1 * k), fill=255)


def look(name, edge):
    image, c, k = canvas()
    draw = ImageDraw.Draw(image)
    e = EDGE if edge else 0
    if name == "BiggerDot":
        disc(draw, c, k, 3.5 + e)
    elif name == "SmallCross":
        # (The edge reaches back over the gap's end too, so the arm is ringed all round.)
        cross(draw, c, k, 2.5 - e, 7 + e, 1.6 + 2 * e)
    elif name == "OpenCircle":
        ring(image, c, k, 5.5, 1.4 + 2 * e)
    elif name == "GameDot":
        # (Only for the pictures in the page's list: the game's own 4 x 4 dot.)
        disc(draw, c, k, 2 + e)
    elif name == "DotInCircle":
        ring(image, c, k, 6.5, 1.2 + 2 * e)
        disc(draw, c, k, 1.6 + e)
    alpha = image.resize((UNITS * PX, UNITS * PX), Image.LANCZOS)
    out = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


NAMES = ("BiggerDot", "SmallCross", "OpenCircle", "DotInCircle")


def icon(name):
    """The look as a picture for Interface › Crosshair's list and row: the middle 16 units, white on
    its dark edge, 64 x 64. Tinted, its edge stays dark."""
    mark, edge = look(name, False), look(name, True)
    black = Image.new("RGBA", edge.size, (0, 0, 0, 0))
    black.putalpha(edge.split()[3].point(lambda a: int(a * 0.85)))
    black.alpha_composite(mark)
    q = UNITS * PX // 4
    return black.crop((q, q, 3 * q, 3 * q))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    pictures = {}
    for name in NAMES:
        for edge in (False, True):
            picture = look(name, edge)
            file = OUT / (name + ("Edge" if edge else "") + ".tga")
            picture.save(file, compression=None)
            pictures[name, edge] = picture
    for name in NAMES + ("GameDot",):
        icon(name).save(OUT / (name + "Icon.tga"))
    if "--preview" in sys.argv:
        size = UNITS * PX
        sheet = Image.new("RGBA", (size * len(NAMES), size), (90, 110, 130, 255))
        for i, name in enumerate(NAMES):
            under = pictures[name, True].copy()
            under.putalpha(under.split()[3].point(lambda a: int(a * 0.75)))
            black = Image.new("RGBA", under.size, (0, 0, 0, 0))
            black.putalpha(under.split()[3])
            sheet.alpha_composite(black, (i * size, 0))
            sheet.alpha_composite(pictures[name, False], (i * size, 0))
        sheet.save("/tmp/crosshair_preview.png")
    print("wrote", ", ".join(NAMES), "and their edges to", OUT)


if __name__ == "__main__":
    main()
