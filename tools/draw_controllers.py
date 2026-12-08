"""Draws Padline's own pictures of the controllers ConsolePort has none for (the 2026 Steam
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
    image = canvas()
    d = ImageDraw.Draw(image)
    # Shoulders, then the body with its two grips.
    d.rounded_rectangle((150, 232, 380, 290), 26, fill=(46, 48, 53), outline=RIM, width=3)
    d.rounded_rectangle((644, 232, 874, 290), 26, fill=(46, 48, 53), outline=RIM, width=3)
    d.rounded_rectangle((90, 262, 934, 600), 150, fill=BODY, outline=EDGE, width=4)
    d.rounded_rectangle((90, 420, 330, 820), 120, fill=BODY, outline=EDGE, width=4)
    d.rounded_rectangle((694, 420, 934, 820), 120, fill=BODY, outline=EDGE, width=4)
    d.rectangle((130, 420, 894, 596), fill=BODY)
    stick(d, 240, 370, 54)
    stick(d, 784, 370, 54)
    dpad(d, 380, 470, 26, 24)
    face(d, 644, 470, 44, 23)
    pad(d, (300, 540, 470, 690))
    pad(d, (554, 540, 724, 690))
    pill(d, 440, 330)
    pill(d, 584, 330)
    d.ellipse((492, 380, 532, 420), fill=PART, outline=RIM, width=3)
    # Back buttons L4/L5 and R4/R5 show as marks on the grips.
    for x in (170, 854):
        for y in (690, 760):
            d.rounded_rectangle((x - 30, y - 10, x + 30, y + 10), 10, fill=(56, 58, 64), outline=RIM, width=2)
    spots = {
        "lt": (200, 238), "rt": (824, 238), "lb": (300, 262), "rb": (724, 262), "view": (440, 330), "menu": (584, 330),
        "l3": (240, 370), "r3": (784, 370), "up": (380, 420), "down": (380, 520), "dleft": (330, 470), "dright": (430, 470),
        "top": (644, 426), "left": (600, 470), "right": (688, 470), "bottom": (644, 514),
        "p1": (170, 690), "p2": (854, 690), "p3": (170, 760), "p4": (854, 760),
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
