"""Draws FamiliarPad's own pictures of the controllers ConsolePort has none for (the 2026 Steam
Controller and the Legion Go S) into Media/Controllers as 512 x 512 TGA files, and prints each
button's place in pixels of a 1024 x 1024 picture for ns.PICTURES in Core/Devices.lua.

    python tools/draw_controllers.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parent.parent / "Media" / "Controllers"
BODY, EDGE, PART, RIM, LABEL = (38, 40, 44), (70, 73, 80), (24, 25, 28), (88, 92, 100), (205, 208, 214)


def canvas():
    return Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))


def shadowed(image):
    alpha = image.split()[3].filter(ImageFilter.GaussianBlur(14))
    shadow = Image.new("RGBA", image.size, (0, 0, 0, 0))
    shadow.putalpha(alpha.point(lambda a: a * 0.55))
    out = Image.new("RGBA", image.size, (0, 0, 0, 0))
    out.alpha_composite(shadow, (0, 10))
    out.alpha_composite(image)
    return out


def stick(d, x, y, r=62):
    d.ellipse((x - r - 14, y - r - 14, x + r + 14, y + r + 14), fill=PART, outline=RIM, width=4)
    d.ellipse((x - r, y - r, x + r, y + r), fill=(52, 54, 60), outline=RIM, width=3)
    d.ellipse((x - r + 22, y - r + 22, x + r - 22, y + r - 22), outline=(64, 67, 74), width=3)


def dpad(d, x, y, arm=34, w=30):
    d.rounded_rectangle((x - w, y - arm - w, x + w, y + arm + w), 8, fill=PART, outline=RIM, width=3)
    d.rounded_rectangle((x - arm - w, y - w, x + arm + w, y + w), 8, fill=PART, outline=RIM, width=3)
    d.rectangle((x - w + 3, y - w + 3, x + w - 3, y + w - 3), fill=PART)


def face(d, x, y, gap=50, r=26):
    for name, (dx, dy) in {"Y": (0, -gap), "X": (-gap, 0), "B": (gap, 0), "A": (0, gap)}.items():
        cx, cy = x + dx, y + dy
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=PART, outline=RIM, width=3)
        d.text((cx, cy), name, fill=LABEL, anchor="mm", font_size=28)


def pill(d, x, y, w=44, h=20):
    d.rounded_rectangle((x - w / 2, y - h / 2, x + w / 2, y + h / 2), h / 2, fill=PART, outline=RIM, width=3)


def pad(d, box):
    d.rounded_rectangle(box, 28, fill=(32, 34, 38), outline=RIM, width=3)


def steam_controller():
    """The 2026 Steam Controller, from the front: D-pad top left, A/B/X/Y top right, the two sticks
    close together in the middle, a square trackpad under each, the "..." button between the pads
    and the Steam button between the sticks. Its four back buttons show as marks on the grips."""
    image = canvas()
    d = ImageDraw.Draw(image)
    # Shoulders.
    d.rounded_rectangle((150, 236, 360, 290), 24, fill=(46, 48, 53), outline=RIM, width=3)
    d.rounded_rectangle((664, 236, 874, 290), 24, fill=(46, 48, 53), outline=RIM, width=3)
    # Body: one outline made of a wide top, a middle that dips between the trackpads, and two
    # long grips that splay out and down.
    mask = Image.new("L", image.size, 0)
    m = ImageDraw.Draw(mask)
    m.rounded_rectangle((96, 262, 928, 580), 120, fill=255)
    m.rounded_rectangle((300, 300, 724, 668), 70, fill=255)
    for grip in ((96, 420, 360, 820), (664, 420, 928, 820)):
        m.rounded_rectangle(grip, 120, fill=255)
    # Soften the joins so the outline reads as one moulded shell.
    mask = mask.filter(ImageFilter.GaussianBlur(18)).point(lambda v: 255 if v > 110 else 0)
    edge = mask.filter(ImageFilter.MaxFilter(9))
    image.paste(Image.new("RGBA", image.size, EDGE + (255,)), (0, 0), edge)
    image.paste(Image.new("RGBA", image.size, BODY + (255,)), (0, 0), mask)
    # Top row: D-pad, View, Steam, Menu, A/B/X/Y.
    dpad(d, 230, 360, 30, 24)
    pill(d, 380, 318, 40, 18)
    d.ellipse((488, 312, 536, 360), fill=PART, outline=RIM, width=3)
    d.ellipse((502, 326, 522, 346), outline=LABEL, width=3)
    pill(d, 644, 318, 40, 18)
    face(d, 794, 360, 46, 22)
    # Sticks, close together, then a square trackpad under each and "..." between them.
    stick(d, 410, 400, 46)
    stick(d, 614, 400, 46)
    pad(d, (250, 486, 420, 650))
    pad(d, (604, 486, 774, 650))
    pill(d, 512, 600, 46, 20)
    for x in (493, 512, 531):
        d.ellipse((x - 3, 597, x + 3, 603), fill=LABEL)
    # Back buttons L4/L5 and R4/R5 as marks on the grips.
    for x in (180, 844):
        for y in (690, 750):
            d.rounded_rectangle((x - 30, y - 10, x + 30, y + 10), 10, fill=(56, 58, 64), outline=RIM, width=2)
    spots = {
        "lt": (200, 242), "rt": (824, 242), "lb": (290, 266), "rb": (734, 266), "view": (380, 318), "menu": (644, 318),
        "l3": (410, 400), "r3": (614, 400), "up": (230, 314), "down": (230, 406), "dleft": (184, 360), "dright": (276, 360),
        "top": (794, 314), "left": (748, 360), "right": (840, 360), "bottom": (794, 406),
        "p1": (180, 690), "p2": (844, 690), "p3": (180, 750), "p4": (844, 750),
    }
    return shadowed(image), spots


def legion_go_s():
    image = canvas()
    d = ImageDraw.Draw(image)
    d.rounded_rectangle((70, 300, 954, 720), 90, fill=BODY, outline=EDGE, width=4)
    d.rounded_rectangle((100, 280, 260, 330), 22, fill=(46, 48, 53), outline=RIM, width=3)
    d.rounded_rectangle((764, 280, 924, 330), 22, fill=(46, 48, 53), outline=RIM, width=3)
    # The screen.
    d.rounded_rectangle((262, 330, 762, 690), 20, fill=(14, 15, 18), outline=(60, 62, 68), width=4)
    d.rounded_rectangle((280, 348, 744, 672), 10, fill=(22, 26, 34))
    stick(d, 170, 420, 46)
    dpad(d, 170, 580, 26, 22)
    face(d, 856, 420, 42, 21)
    stick(d, 856, 590, 46)
    pill(d, 170, 670, 40, 18)
    pill(d, 856, 680, 40, 18)
    spots = {
        "lt": (150, 286), "rt": (874, 286), "lb": (210, 312), "rb": (814, 312), "view": (170, 670), "menu": (856, 680),
        "l3": (170, 420), "r3": (856, 590), "up": (170, 532), "down": (170, 628), "dleft": (122, 580), "dright": (218, 580),
        "top": (856, 378), "left": (814, 420), "right": (898, 420), "bottom": (856, 462),
        # Its two back buttons; the Deck's other two (L5, R5) get a place below them.
        "p1": (110, 520), "p2": (914, 520), "p3": (110, 600), "p4": (914, 600),
    }
    return shadowed(image), spots


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, draw in (("SteamController", steam_controller), ("LegionGoS", legion_go_s)):
        image, spots = draw()
        image.resize((512, 512), Image.LANCZOS).save(OUT / f"{name}.tga")
        places = ", ".join(f"{spot} = {{ {x}, {y} }}" for spot, (x, y) in spots.items())
        print(f"{name}: {places}")


if __name__ == "__main__":
    main()
