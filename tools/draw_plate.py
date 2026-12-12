"""Draws the Interact Prompt's plate into Media/Prompt/Plate.tga: FamiliarPad's own art (the author, 11 Dec
10:44 PM: "it may look a bit nicer but not exaggerated"). A dark plate with pointed ends, a thin gold
edge, a dark gap, a soft gold inner line, and a dark fill a little lighter at the top. No glow.

UI/InteractPrompt.lua draws it in three parts: the left CAP pixels, the middle stretched to fit the
words, the right CAP pixels. Keep CAP and the sizes the same there.

    python tools/draw_plate.py            writes Media/Prompt/Plate.tga (256 x 64)
    python tools/draw_plate.py --preview  also /tmp/plate_preview.png, on a grey ground
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "Media" / "Prompt"
W, H, OVER = 256, 64, 4
CAP = 32                      # the pointed end, in the picture's pixels (UI/InteractPrompt.lua: PLATE_CAP)
POINT = 26                    # how far the point reaches in from the end
GOLD_TOP, GOLD_BOTTOM = (232, 192, 106), (154, 111, 30)
GAP = (11, 10, 9)
INNER = (232, 192, 106, 72)
FILL_TOP, FILL_BOTTOM = (29, 24, 18), (14, 12, 10)


def shape(inset):
    """The plate's outline, pointed at both ends, moved in by inset (big pixels)."""
    w, h, p = W * OVER, H * OVER, POINT * OVER
    i = inset
    # (Moving a pointed end in by i along its edge moves its tip in by about i * 1.6.)
    tip = i * 1.6
    return [(p + i * 0.6, i), (w - p - i * 0.6, i), (w - tip, h / 2), (w - p - i * 0.6, h - i),
            (p + i * 0.6, h - i), (tip, h / 2)]


def gradient(top, bottom):
    sheet = Image.new("RGBA", (W * OVER, H * OVER))
    draw = ImageDraw.Draw(sheet)
    for y in range(H * OVER):
        t = y / (H * OVER - 1)
        colour = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        draw.line([(0, y), (W * OVER, y)], fill=colour + (255,))
    return sheet


def layer(image, inset, paint):
    mask = Image.new("L", image.size, 0)
    ImageDraw.Draw(mask).polygon(shape(inset), fill=255)
    if isinstance(paint, Image.Image):
        sheet = paint.copy()
        sheet.putalpha(mask)
    else:
        sheet = Image.new("RGBA", image.size, paint[:3] + (0,))
        alpha = paint[3] if len(paint) > 3 else 255
        sheet.putalpha(mask.point(lambda v: v * alpha // 255))
    image.alpha_composite(sheet)


def plate():
    image = Image.new("RGBA", (W * OVER, H * OVER), (0, 0, 0, 0))
    edge = 3 * OVER // 2
    layer(image, 0, gradient(GOLD_TOP, GOLD_BOTTOM))     # the gold edge
    layer(image, edge, GAP + (255,))                     # a dark gap
    layer(image, edge + 4 * OVER // 2, INNER)            # the soft inner line
    layer(image, edge + 6 * OVER // 2, gradient(FILL_TOP, FILL_BOTTOM))  # the fill
    return image.resize((W, H), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    image = plate()
    image.save(OUT / "Plate.tga")
    if "--preview" in sys.argv:
        ground = Image.new("RGBA", (W + 40, H + 40), (70, 70, 70, 255))
        ground.alpha_composite(image, (20, 20))
        ground.save("/tmp/plate_preview.png")
    print("wrote", OUT / "Plate.tga")


if __name__ == "__main__":
    main()
