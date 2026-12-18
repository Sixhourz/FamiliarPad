"""Makes FamiliarPad's Legion Go S picture (Media/Controllers/LegionGoS.tga) from Lenovo's front
photo of the Legion Go 2: the screen cut out, the two controller halves joined by a flat dark
grip block with four blue lights, as Lenovo's own controller grip looks. The front buttons sit as
on the Legion Go S. The photo itself isn't kept in the repo; pass its path.

    python tools/legion_picture.py path/to/LEGION-GoFront.png

Prints each button's place in pixels of a 1024 x 1024 picture for ns.PICTURES in Core/Devices.lua.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "Media" / "Controllers" / "LegionGoS.tga"
# The photo's columns where the screen starts and ends (800 x 347 photo).
LEFT_END, RIGHT_START = 153, 645
S = 4  # drawn at four times the photo's size, then made smaller

SPOTS = {
    "lt": (170, 160), "rt": (854, 160), "lb": (260, 115), "rb": (764, 115), "view": (275, 705), "menu": (275, 625),
    "l3": (213, 282), "r3": (752, 462), "up": (272, 412), "down": (272, 512), "dleft": (222, 462), "dright": (322, 462),
    "top": (815, 228), "left": (760, 282), "right": (870, 282), "bottom": (815, 335),
    # Its two back buttons (Y1, Y2) on the outer edges; the Deck's other two below them.
    "p1": (100, 560), "p2": (924, 640), "p3": (110, 680), "p4": (914, 740),
}


def joined(photo):
    width, height = photo.size
    left = photo.crop((0, 0, LEFT_END, height))
    right = photo.crop((RIGHT_START, 0, width, height))
    left, right = left.crop(left.getbbox()), right.crop(right.getbbox())
    left = left.resize((left.width * S, left.height * S), Image.LANCZOS)
    right = right.resize((right.width * S, right.height * S), Image.LANCZOS)
    gap = 112 * S
    w, h = left.width + gap + right.width, max(left.height, right.height)
    out = Image.new("RGBA", (w, h))
    x0, x1, top, bot = left.width + 2 * S, left.width + gap - 2 * S, 6 * S, h - 4 * S
    shade = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        v = int(46 - 12 * max(0, min(1, (y - top) / (bot - top))))
        shade[y, :, :3] = (v, v, v + 1)
        shade[y, :, 3] = 255
    mask = Image.new("L", (w, h))
    ImageDraw.Draw(mask).rounded_rectangle((x0, top, x1, bot), radius=6 * S, fill=255)
    block = Image.new("RGBA", (w, h))
    block.paste(Image.fromarray(shade), (0, 0), mask)
    d = ImageDraw.Draw(block)
    d.line((x0 + 6 * S, top + S, x1 - 6 * S, top + S), fill=(80, 80, 82, 255), width=S)
    d.rounded_rectangle((x0, top, x1, bot), radius=6 * S, outline=(20, 20, 21, 255), width=S)
    middle, lights_y = (x0 + x1) // 2, top + 28 * S
    xs = [middle + int((i - 1.5) * 21 * S) for i in range(4)]
    glow = Image.new("RGBA", (w, h))
    for x in xs:
        ImageDraw.Draw(glow).ellipse((x - 9 * S, lights_y - 9 * S, x + 9 * S, lights_y + 9 * S), fill=(40, 90, 255, 150))
    block.alpha_composite(glow.filter(ImageFilter.GaussianBlur(5 * S)))
    for x in xs:
        d.ellipse((x - 6 * S, lights_y - 6 * S, x + 6 * S, lights_y + 6 * S), fill=(25, 60, 230, 255),
            outline=(10, 20, 60, 255), width=S)
        d.ellipse((x - 3 * S, lights_y - 4 * S, x + 2 * S, lights_y), fill=(150, 190, 255, 255))
    out.alpha_composite(block)
    out.alpha_composite(left, (0, 0))
    out.alpha_composite(right, (left.width + gap, 0))
    seams = ImageDraw.Draw(out)
    for x in (left.width, left.width + gap):
        seams.line((x, top + 2 * S, x, bot - 2 * S), fill=(6, 6, 7, 255), width=2 * S)
    return out


def main():
    whole = joined(Image.open(sys.argv[1]).convert("RGBA"))
    scale = 880 / whole.height
    whole = whole.resize((round(whole.width * scale), 880), Image.LANCZOS)
    canvas = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    canvas.alpha_composite(whole, ((1024 - whole.width) // 2, (1024 - whole.height) // 2))
    canvas.resize((512, 512), Image.LANCZOS).save(OUT)
    print("LegionGoS: " + ", ".join(f"{spot} = {{ {x}, {y} }}" for spot, (x, y) in SPOTS.items()))


if __name__ == "__main__":
    main()
