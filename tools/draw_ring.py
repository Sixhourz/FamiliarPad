"""Draws the parts of FamiliarPad's ring wheel into Media/Ring as TGA files: FamiliarPad's own art, made
to sit beside WoW Forever's own wheel (its Start menu): a bronze rim and hub, and a soft light for the slice
picked. UI/Wheel.lua puts them together for any number of slices; the dark fill behind them (its
darkness is a setting) and the dividers between the slices are drawn in the game.

    python tools/draw_ring.py            writes Wheel.tga, Glow.tga, Disc.tga, HoldRing.tga, RingIcon.tga and Slice1.tga to
                                         Slice12.tga
    python tools/draw_ring.py --preview  also /tmp/ring_preview.png: a wheel of eight, as in the game

The places below (parts of the wheel's radius) are the ones UI/Wheel.lua uses: keep them the same.
"""
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "Media" / "Ring"
DARK, BRONZE, LIGHT, FILL = (30, 24, 18), (112, 98, 66), (176, 158, 112), (22, 11, 10)
RIM_OUT, RIM_IN = 0.985, 0.945      # the rim, from its outer edge to its inner
HUB_OUT, HUB_IN = 0.400, 0.355      # the hub's ring; inside HUB_IN is the hub's dark middle
# (Thin, as the game's own wheel's are: the widths the author has seen since 8 Dec.)
NEAR, FAR = 0.65, 1.0                # the fill's darkness at the hub and at the rim, as parts of the
# Background setting: lighter in the middle, darker toward the rim, as the game's own wheel
# (gamepad-radial-menu-wheelbg: about 35% dark by the hub, 70% by the rim). The author, 11 Dec: "a
# little bit of transparency", for every ring.
SIZE, OVER = 512, 4                 # the picture, and how much bigger it is drawn first


def band(image, centre, radius, outer, inner, edge=0.008):
    """A bronze ring between two dark lines, a lighter line along its middle. Each line is drawn
    on a sheet of its own and laid on: (until 11 Dec each line's clearing wiped the inner half of
    the lines under it, so the rim and hub were half as wide as these numbers said, and a thin
    gap showed between the hub's ring and its dark middle.)"""
    def ring(a, b, colour):
        ra, rb = a * radius, b * radius
        mask = Image.new("L", image.size, 0)
        draw = ImageDraw.Draw(mask)
        draw.ellipse((centre - ra, centre - ra, centre + ra, centre + ra), fill=255)
        draw.ellipse((centre - rb, centre - rb, centre + rb, centre + rb), fill=0)
        sheet = Image.new("RGBA", image.size, colour + (0,))
        sheet.putalpha(mask)
        image.alpha_composite(sheet)
    middle = (outer + inner) / 2
    ring(outer, inner, DARK)
    ring(outer - edge, inner + edge, BRONZE)
    ring(middle + 0.004, middle - 0.004, LIGHT)
    return inner


def wheel():
    big = SIZE * OVER
    centre, radius = big / 2, big / 2
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    # (Each ring on its own sheet: drawing a ring clears its middle.)
    for outer, inner in ((RIM_OUT, RIM_IN), (HUB_OUT, HUB_IN)):
        band(image, centre, radius, outer, inner)
    hub = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    r = HUB_IN * radius + 2
    ImageDraw.Draw(hub).ellipse((centre - r, centre - r, centre + r, centre + r), fill=FILL + (236,))
    hub.alpha_composite(image)
    image = hub.resize((SIZE, SIZE), Image.LANCZOS)
    # A soft shadow under the rim and hub, so they stand off whatever is behind.
    alpha = image.split()[3].filter(ImageFilter.GaussianBlur(3))
    shadow = Image.new("RGBA", image.size, (0, 0, 0, 0))
    shadow.putalpha(alpha.point(lambda a: int(a * 0.5)))
    shadow.alpha_composite(image)
    return shadow


def disc(size=256):
    """The wheel's fill: a white disc out to the middle of the rim, so its edge is always under the
    rim, with no gap at any size (the game's round mask has a soft margin of its own and left a gap
    between the fill and the rim: the author's screenshot, 11 Dec). Lighter by the hub, darker toward the
    rim (NEAR to FAR); the game tints it and sets its darkness (the Background setting)."""
    big = size * OVER
    image = Image.new("L", (big, big), 0)
    pixels = image.load()
    edge = (RIM_IN + RIM_OUT) / 2
    c = (big - 1) / 2
    for y in range(big):
        for x in range(big):
            r = math.hypot(x - c, y - c) / (big / 2)
            if r <= edge:
                depth = max(0.0, min(1.0, (r - HUB_OUT) / (RIM_IN - HUB_OUT)))
                pixels[x, y] = int(255 * (NEAR + (FAR - NEAR) * depth) + 0.5)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(image.resize((size, size), Image.LANCZOS))
    return out


def glow():
    size = 128
    image = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    pixels = image.load()
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - (size - 1) / 2, y - (size - 1) / 2) / (size / 2)
            pixels[x, y] = (255, 255, 255, int(255 * max(0, 1 - d) ** 2))
    return image


def wedge(count, size=256):
    """The slice picked, lit as a whole (as ConsolePort's ring manager lights its active slice):
    a white wedge between the hub and the rim, centred on the top, brighter toward the rim. The
    game tints it gold and turns it to the slice picked (Texture:SetRotation)."""
    big = size * OVER
    image = Image.new("L", (big, big), 0)
    pixels = image.load()
    centre = (big - 1) / 2
    half = math.pi / count
    soft = 0.012  # (a soft edge, as a part of the radius)
    for y in range(big):
        for x in range(big):
            dx, dy = x - centre, centre - y
            r = math.hypot(dx, dy) / (big / 2)
            if r < HUB_OUT - soft or r > RIM_IN + soft:
                continue
            edge = min(r - HUB_OUT, RIM_IN - r)
            if count > 1:
                angle = abs(math.atan2(dx, dy))
                edge = min(edge, (half - angle) * r)
            if edge <= -soft:
                continue
            fade = max(0.0, min(1.0, (edge + soft) / (2 * soft)))
            depth = (r - HUB_OUT) / (RIM_IN - HUB_OUT)
            pixels[x, y] = int(255 * fade * (0.35 + 0.65 * max(0.0, min(1.0, depth)) ** 1.5))
    alpha = image.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(alpha)
    return out


def preview(count=8, picked=2):
    """What UI/Wheel.lua makes of the parts: the fill, the light, the dividers, then the rim."""
    size = SIZE
    out = Image.new("RGBA", (size, size), (70, 40, 30, 255))
    centre, radius = size / 2, size / 2
    fill = Image.new("RGBA", (size, size), FILL + (0,))
    fill.putalpha(disc(size).split()[3].point(lambda a: int(a * 0.85)))
    out.alpha_composite(fill)
    angle = (picked - 1) * 2 * math.pi / count
    at = 0.65 * radius
    lit = wedge(count, size).rotate(-math.degrees(angle), resample=Image.BICUBIC)
    tint = Image.new("RGBA", lit.size, (240, 180, 76, 0))
    tint.putalpha(lit.split()[3].point(lambda a: int(a * 0.5)))
    out.alpha_composite(tint)
    draw = ImageDraw.Draw(out)
    for index in range(count):
        edge = (index + 0.5) * 2 * math.pi / count
        a, b = (HUB_IN + HUB_OUT) / 2 * radius, (RIM_IN + RIM_OUT) / 2 * radius
        ends = [(centre + d * math.sin(edge), centre - d * math.cos(edge)) for d in (a, b)]
        gold = index in (picked - 1, (picked - 2) % count)
        for width, colour in ((9, DARK), (5, (240, 180, 76) if gold else BRONZE), (1, (255, 235, 180) if gold else LIGHT)):
            draw.line(ends, fill=colour + (255,), width=width)
    out.alpha_composite(wheel())
    # Stand-ins for the slices' icons (the game's round slots) and the name in the hub.
    draw = ImageDraw.Draw(out)
    colours = [(92, 132, 190), (214, 170, 70), (150, 90, 170), (90, 160, 110), (190, 90, 80), (120, 120, 130),
        (70, 150, 170), (200, 140, 90)]
    for index in range(count):
        middle = index * 2 * math.pi / count
        x, y = centre + at * math.sin(middle), centre - at * math.cos(middle)
        r = (44 * (1.2 if index + 1 == picked else 1) / 2) * (radius / (110 / 0.65))
        edge = (240, 180, 76) if index + 1 == picked else (150, 150, 150)
        draw.ellipse((x - r, y - r, x + r, y + r), fill=colours[index % len(colours)] + (255,), outline=edge + (255,), width=3)
    from PIL import ImageFont
    try:
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", 20)
    except OSError:
        font = ImageFont.load_default()
    for line, text in enumerate(("Retribution", "Aura")):
        width = draw.textlength(text, font=font)
        draw.text((centre - width / 2, centre - 24 + line * 24), text, fill=(240, 180, 76, 255), font=font)
    return out


HOLD_IN, HOLD_OUT = 0.62, 0.77     # the hold timer's ring (UI/HoldTimer.lua), where the game's own
# press-and-hold ring sits in its 78 px picture (gamepad-press&hold-loadbar: 24 to 30 of 39), so the
# game's dark track behind it (gamepad-press&hold-loadbar-bg) lines up.


def hold_ring(size=128):
    """The hold timer's ring: a plain white ring, tinted gold in the game and swept round as the hold
    fills (a cooldown's swipe takes a file, not one of the game's atlas pictures)."""
    big = size * OVER
    image = Image.new("L", (big, big), 0)
    pixels = image.load()
    c = (big - 1) / 2
    for y in range(big):
        for x in range(big):
            r = math.hypot(x - c, y - c) / (big / 2)
            if HOLD_IN <= r <= HOLD_OUT:
                pixels[x, y] = 255
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.putalpha(image.resize((size, size), Image.LANCZOS))
    return out


def ring_icon(size=64, count=6):
    """FamiliarPad's ring, drawn small for the rail and other places a picture names Rings (the game's
    own pictures for rings are paintings on a black ground: the author, 11 Dec 5:01 PM). A dark fill, gold
    dividers from hub to rim, a gold rim and hub, on a clear ground, thick enough to read at 20."""
    big = size * OVER
    c, R = big / 2, big / 2 * 0.94
    image = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    gold, dark = (240, 180, 76, 255), DARK + (255,)
    draw.ellipse((c - R, c - R, c + R, c + R), fill=FILL + (230,))
    hub = R * 0.34
    for index in range(count):
        edge = (index + 0.5) * 2 * math.pi / count
        ends = [(c + d * math.sin(edge), c - d * math.cos(edge)) for d in (hub, R)]
        draw.line(ends, fill=dark, width=int(big * 0.07))
        draw.line(ends, fill=gold, width=int(big * 0.035))
    for radius, width in ((R, 0.1), (hub, 0.08)):
        w = big * width
        draw.ellipse((c - radius, c - radius, c + radius, c + radius), outline=dark, width=int(w))
        inner = radius - w * 0.2
        draw.ellipse((c - inner, c - inner, c + inner, c + inner), outline=gold, width=int(w * 0.6))
    draw.ellipse((c - hub * 0.7, c - hub * 0.7, c + hub * 0.7, c + hub * 0.7), fill=FILL + (255,))
    return image.resize((size, size), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, image in (("Wheel", wheel()), ("Glow", glow()), ("Disc", disc()), ("HoldRing", hold_ring()), ("RingIcon", ring_icon())):
        image.save(OUT / f"{name}.tga")
        print(f"{name}.tga {image.size[0]} x {image.size[1]}")
    for count in range(1, 13):
        wedge(count).save(OUT / f"Slice{count}.tga")
    print("Slice1.tga to Slice12.tga")
    if "--preview" in sys.argv:
        preview().save("/tmp/ring_preview.png")
        print("/tmp/ring_preview.png")


if __name__ == "__main__":
    main()
