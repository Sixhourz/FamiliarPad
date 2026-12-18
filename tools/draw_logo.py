"""Makes the add-on list's picture, Media/Logo/Logo.tga, from the CurseForge logo (docs/images/logo-400.png),
so the game's add-on list shows the same wheel and controller as the project page.

The toc names it (`## IconTexture: Interface\\AddOns\\FamiliarPad\\Media\\Logo\\Logo`). The game wants a
picture whose sides are a power of two; 64 x 64 stays sharp at the list's size.

    python tools/draw_logo.py            writes Media/Logo/Logo.tga (64 x 64)
"""
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "docs" / "images" / "logo-400.png"
OUT = ROOT / "Media" / "Logo" / "Logo.tga"
SIZE = 64


def main():
    image = Image.open(SOURCE).convert("RGBA").resize((SIZE, SIZE), Image.LANCZOS)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    image.save(OUT)
    print(f"wrote {OUT.relative_to(ROOT)} ({SIZE} x {SIZE})")


if __name__ == "__main__":
    main()
