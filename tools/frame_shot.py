"""Frame plain in-game screenshots for the CurseForge gallery.

Each shot is put on a 1920 x 1080 card: a dark, blurred copy of the same
scene behind it, a caption in the game's font over it, a thin gold edge and
a soft shadow round it, and, if asked, a zoomed close-up of one part. The
screenshot itself is never painted over: what the player sees is what the
game drew.

    python tools/frame_shot.py shots.json OUT_DIR
    python tools/frame_shot.py --one shot.png out.png "Title" "Subtitle"

shots.json is a list of objects:
    {"file": "bar.png", "title": "...", "subtitle": "...",
     "crop": [x, y, w, h], "zoom": [x, y, w, h], "zoom_side": "right",
     "zoom_scale": 2}
"file" is relative to the json file. "crop" (optional) cuts a full-screen
shot down to the part that matters. "zoom" (optional) is a box in the
(cropped) shot's own pixels; the close-up hangs over the shot's left or
right edge, ringed in gold, with a line back to where it is.

The caption uses Friz Quadrata from the game's own Fonts folder when found
(--font, FAMILIARPAD_FONT, or the default install path); the font is never
copied into the repo. Needs Pillow (python -m pip install pillow).
"""

import argparse
import json
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

W, H = 1920, 1080
GOLD = (255, 209, 0)
EDGE = (150, 118, 52)
PARCHMENT = (226, 214, 190)
SHADE = (14, 10, 7)
MAX_UPSCALE = 1.75

GAME_FONTS = [
    r"C:\Program Files (x86)\World of Warcraft\_forever_\Fonts\FRIZQT__.TTF",
    r"C:\Program Files (x86)\World of Warcraft\_retail_\Fonts\FRIZQT__.TTF",
]
FALLBACK_FONTS = ["DejaVuSerif-Bold.ttf", "DejaVuSerif.ttf", "georgiab.ttf"]
LOGO = os.path.join(os.path.dirname(__file__), "..", "docs", "images", "logo-400.png")


def find_font(wanted):
    for path in [wanted, os.environ.get("FAMILIARPAD_FONT")] + GAME_FONTS:
        if path and os.path.isfile(path):
            return path
    return None


def load_font(path, size):
    if path:
        return ImageFont.truetype(path, size)
    for name in FALLBACK_FONTS:
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def backdrop(shot):
    """The scene itself, blurred and darkened, so each card has its own colour."""
    small = shot.convert("RGB")
    scale = max(W / small.width, H / small.height) / 4
    small = small.resize((max(1, int(small.width * scale)), max(1, int(small.height * scale))))
    left = (small.width - W // 4) // 2
    top = (small.height - H // 4) // 2
    small = small.crop((left, top, left + W // 4, top + H // 4))
    small = small.filter(ImageFilter.GaussianBlur(9))
    dark = Image.new("RGB", small.size, SHADE)
    small = Image.blend(small, dark, 0.72)
    # Vignette: darker towards the corners.
    mask = Image.new("L", small.size, 0)
    ImageDraw.Draw(mask).ellipse(
        (-small.width * 0.15, -small.height * 0.1, small.width * 1.15, small.height * 1.25), fill=255
    )
    mask = mask.filter(ImageFilter.GaussianBlur(40))
    small = Image.composite(small, Image.new("RGB", small.size, (4, 3, 2)), mask)
    return small.resize((W, H), Image.BICUBIC).convert("RGBA")


def shadow(card, box, radius=34, offset=18, alpha=200):
    x0, y0, x1, y1 = box
    layer = Image.new("L", (W // 2, H // 2), 0)
    ImageDraw.Draw(layer).rectangle(
        (x0 // 2, (y0 + offset) // 2, x1 // 2, (y1 + offset) // 2), fill=alpha
    )
    layer = layer.filter(ImageFilter.GaussianBlur(radius // 2)).resize((W, H), Image.BICUBIC)
    card.paste(Image.new("RGBA", (W, H), (0, 0, 0, 255)), (0, 0), layer)


def edge(draw, box, width=2):
    x0, y0, x1, y1 = box
    draw.rectangle((x0 - width - 1, y0 - width - 1, x1 + width, y1 + width), outline=(0, 0, 0), width=1)
    draw.rectangle((x0 - width, y0 - width, x1 + width - 1, y1 + width - 1), outline=EDGE, width=width)


def rule(draw, cx, y, half):
    """A thin gold line with a small diamond in the middle, under the title."""
    for x0, x1 in ((cx - half, cx - 10), (cx + 10, cx + half)):
        draw.line((x0, y, x1, y), fill=EDGE, width=1)
    draw.polygon([(cx, y - 5), (cx + 5, y), (cx, y + 5), (cx - 5, y)], fill=GOLD)


def caption(card, font_path, title, subtitle):
    draw = ImageDraw.Draw(card)
    tf = load_font(font_path, 58)
    sf = load_font(font_path, 28)
    y = 44
    if title:
        tw = draw.textlength(title, font=tf)
        draw.text((W / 2 - tw / 2 + 2, y + 3), title, font=tf, fill=(0, 0, 0))
        draw.text((W / 2 - tw / 2, y), title, font=tf, fill=GOLD)
        y += 78
        rule(draw, W // 2, y, min(360, int(tw / 2) + 60))
        y += 18
    if subtitle:
        sw = draw.textlength(subtitle, font=sf)
        draw.text((W / 2 - sw / 2 + 1, y + 2), subtitle, font=sf, fill=(0, 0, 0))
        draw.text((W / 2 - sw / 2, y), subtitle, font=sf, fill=PARCHMENT)
        y += 44
    return y + 22


def badge(card, font_path):
    if not os.path.isfile(LOGO):
        return
    logo = Image.open(LOGO).convert("RGBA").resize((52, 52), Image.LANCZOS)
    card.alpha_composite(logo, (W - 52 - 178, H - 52 - 22))
    draw = ImageDraw.Draw(card)
    draw.text((W - 170, H - 62), "FamiliarPad", font=load_font(font_path, 26), fill=PARCHMENT)


def zoom_callout(card, shot, place, entry):
    """A close-up of one part of the shot, ringed in gold, with a line back to where it is."""
    zx, zy, zw, zh = entry["zoom"]
    k = float(entry.get("zoom_scale", 2))
    sx, sy, s = place
    crop = shot.crop((zx, zy, zx + zw, zy + zh)).resize((int(zw * k), int(zh * k)), Image.LANCZOS)
    side = entry.get("zoom_side", "right")
    cw, ch = crop.size
    shot_x1 = sx + int(shot.width * s)
    cy = min(max(sy + int((zy + zh / 2) * s) - ch // 2, 200), H - ch - 60)
    # Hang the close-up over the shot's edge, never off the card.
    cx = min(shot_x1 + 60, W - 40) - cw if side == "right" else max(sx - 60, 40)
    draw = ImageDraw.Draw(card)
    # Where the close-up comes from, on the shot.
    src = (sx + int(zx * s), sy + int(zy * s), sx + int((zx + zw) * s), sy + int((zy + zh) * s))
    draw.rectangle(src, outline=GOLD, width=2)
    anchor = (src[2], (src[1] + src[3]) // 2) if side == "right" else (src[0], (src[1] + src[3]) // 2)
    target = (cx, cy + ch // 2) if side == "right" else (cx + cw, cy + ch // 2)
    shadow(card, (cx, cy, cx + cw, cy + ch), radius=24, offset=10, alpha=220)
    draw = ImageDraw.Draw(card)
    draw.line((anchor, target), fill=GOLD, width=2)
    card.paste(crop.convert("RGBA"), (cx, cy))
    edge(draw, (cx, cy, cx + cw, cy + ch), width=3)
    draw.rectangle((cx - 3, cy - 3, cx + cw + 2, cy + ch + 2), outline=GOLD, width=1)


def frame(entry, base_dir, font_path):
    shot = Image.open(os.path.join(base_dir, entry["file"])).convert("RGBA")
    if entry.get("crop"):
        x, y, w, h = entry["crop"]
        shot = shot.crop((x, y, x + w, y + h))
    card = backdrop(shot)
    top = caption(card, font_path, entry.get("title", ""), entry.get("subtitle", ""))
    room_w, room_h = W - 2 * 120, H - top - 96
    s = min(room_w / shot.width, room_h / shot.height, MAX_UPSCALE)
    sw, sh = int(shot.width * s), int(shot.height * s)
    sx, sy = (W - sw) // 2, top + (room_h - sh) // 2
    shadow(card, (sx, sy, sx + sw, sy + sh))
    card.paste(shot.resize((sw, sh), Image.LANCZOS), (sx, sy))
    edge(ImageDraw.Draw(card), (sx, sy, sx + sw, sy + sh))
    if entry.get("zoom"):
        zoom_callout(card, shot, (sx, sy, s), entry)
    badge(card, font_path)
    if s > 1.25:
        print(f"  note: {entry['file']} was blown up {s:.2f}x; a bigger crop will look sharper")
    return card.convert("RGB")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("shots", help="shots.json, or with --one the screenshot")
    ap.add_argument("out", help="output folder, or with --one the output file")
    ap.add_argument("title", nargs="?", default="")
    ap.add_argument("subtitle", nargs="?", default="")
    ap.add_argument("--one", action="store_true", help="frame a single screenshot")
    ap.add_argument("--font", help="path to FRIZQT__.TTF")
    args = ap.parse_args()

    font_path = find_font(args.font)
    if not font_path:
        print("Friz Quadrata not found (--font or FAMILIARPAD_FONT); using a stand-in serif.")

    if args.one:
        entry = {"file": os.path.basename(args.shots), "title": args.title, "subtitle": args.subtitle}
        frame(entry, os.path.dirname(os.path.abspath(args.shots)), font_path).save(args.out)
        print(args.out)
        return 0

    with open(args.shots, encoding="utf-8") as fh:
        entries = json.load(fh)
    base = os.path.dirname(os.path.abspath(args.shots))
    os.makedirs(args.out, exist_ok=True)
    for i, entry in enumerate(entries, 1):
        name = f"{i:02d}-{os.path.splitext(os.path.basename(entry['file']))[0]}.png"
        path = os.path.join(args.out, name)
        frame(entry, base, font_path).save(path)
        print(path)
    return 0


if __name__ == "__main__":
    sys.exit(main())
