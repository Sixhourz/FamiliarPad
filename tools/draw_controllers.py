"""Draws FamiliarPad's own pictures of the controllers into Media/Controllers, and prints where each
button sits (pixels of a 1024 x 1024 picture) for ns.PICTURES in Core/Devices.lua.

    python tools/draw_controllers.py                  every controller, as BLP files for the game
    python tools/draw_controllers.py --png DIR Xbox   only some, as PNG files in DIR, to look at

Each shape and place was worked out from the real pad's own size and layout and drawn here from
nothing: no maker's picture, logo or name is in them. The screens show the part of a picture from
32, 224 to 992, 896 (CROP); a drawing stays inside it, its shadow too.
"""
import argparse
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from blp import save_blp  # noqa: E402
from controller_art import Art, Mask, blur, box, circle, mirror, moulded, rounded, spline, whole  # noqa: E402

OUT = Path(__file__).resolve().parent.parent / "Media" / "Controllers"
CROP = (32, 224, 992, 896)

BLACK, INK = (47, 48, 53), (226, 229, 235)
# The colours the letters and shapes are known by.
GREEN, RED, BLUE, YELLOW = (122, 200, 70), (232, 74, 66), (70, 150, 236), (244, 196, 56)
P_GREEN, P_RED, P_BLUE, P_PINK = (72, 206, 172), (238, 104, 110), (124, 164, 240), (226, 146, 206)


def letter(name, colour=INK, scale=1.18):
    return lambda art, x, y, r: art.text(name, x, y, r * scale, colour, r / 26)


def shape(name, colour, width=0.13):
    def draw(art, x, y, r):
        w, q = max(2.6, r * width), r * 0.46
        if name == "cross":
            art.stroke([(x - q, y - q), (x + q, y + q)], w, colour)
            art.stroke([(x - q, y + q), (x + q, y - q)], w, colour)
        elif name == "circle":
            art.stroke(circle(x, y, q * 1.18), w, colour, closed=True)
        elif name == "square":
            art.stroke([(x - q, y - q), (x + q, y - q), (x + q, y + q), (x - q, y + q)], w, colour, closed=True)
        else:
            art.stroke([(x, y - q * 1.25), (x + q * 1.15, y + q * 0.72), (x - q * 1.15, y + q * 0.72)], w, colour, closed=True)
    return draw


PS_MARKS = {"top": shape("triangle", P_GREEN), "right": shape("circle", P_RED), "bottom": shape("cross", P_BLUE), "left": shape("square", P_PINK)}


def letters(top, right, bottom, left, colours=None):
    names = {"top": top, "right": right, "bottom": bottom, "left": left}
    return {spot: letter(name, (colours or {}).get(spot, INK)) for spot, name in names.items()}


def cluster(spots, names, x, y, gap, gapy=None):
    """Four places round a middle, by name: top, right, bottom, left."""
    gapy = gapy or gap
    for name, (dx, dy) in zip(names, ((0, -gapy), (gap, 0), (0, gapy), (-gap, 0))):
        spots[name] = (round(x + dx), round(y + dy))


FACE, CROSS = ("top", "right", "bottom", "left"), ("up", "dright", "down", "dleft")


def faces(art, spots, marks, r, colour=(34, 35, 39), shine=0.55):
    for spot in FACE:
        art.button(*spots[spot], r, colour, marks[spot], shine)


def lines_mark(art, x, y, q, colour=INK, cover=0.85):
    for dy in (-1, 0, 1):
        art.stroke([(x - q, y + dy * q * 0.62), (x + q, y + dy * q * 0.62)], 1.8, colour, cover)


def windows_mark(art, x, y, q, colour=INK, cover=0.85):
    """Two overlapping frames: the View button."""
    art.stroke([(x - q, y - q * 0.75), (x + q * 0.25, y - q * 0.75), (x + q * 0.25, y + q * 0.1), (x - q, y + q * 0.1)], 1.8, colour, cover, closed=True)
    art.stroke([(x + q * 0.25, y - q * 0.2), (x + q, y - q * 0.2), (x + q, y + q * 0.75), (x - q * 0.35, y + q * 0.75), (x - q * 0.35, y + q * 0.1)], 1.8, colour, cover)


def shoulders(art, trigger, bumper, colour=(38, 39, 43), shine=0.35):
    """The triggers and bumpers, seen over the top edge; drawn before the body, which covers their feet."""
    for points in (trigger, mirror(trigger)):
        mask = Mask(spline(points))
        art.part(mask, rounded(mask, 14, 16, 3), tuple(c * 0.86 for c in colour), shine * 0.7, 26, 0.5)
    for points in (bumper, mirror(bumper)):
        mask = Mask(spline(points))
        art.shadow(mask, -2, 4, 0.55)
        art.part(mask, rounded(mask, 9, 9, 3), colour, shine, 34, 0.5)


def body(art, outline, colour=BLACK, width=46, height=78, smooth=13, shine=0.13, tight=14, grain=0.07, rim=0.42):
    mask = Mask(outline)
    art.shadow(mask, -3, 4, 0.5)
    art.part(mask, moulded(mask, width, height, smooth), colour, shine, tight, rim, grain)
    return mask


def shade(art, mask, x, y, rx, ry, colour, cover):
    """A soft pool of light or dark on the shell."""
    gx, gy = mask.grid()
    pool = np.exp(-(((gx - x) / rx) ** 2 + ((gy - y) / ry) ** 2))
    art.lay(mask.copy(mask.a * pool), colour, cover, on=True)


def dots(art, places, r, colour=(8, 8, 10)):
    for x, y in places:
        art.lay(Mask(circle(x, y + 1.2, r)), (255, 255, 255), 0.13, on=True)
        art.lay(Mask(circle(x, y, r)), colour, 0.95, on=True)


def xbox():
    """The Xbox pad since 2020: 153 mm across, sticks apart, a round dish under its cross."""
    art, spots = Art(), {}
    shoulders(art,
        [(236, 300), (240, 252), (268, 235), (318, 236), (346, 254), (352, 300)],
        [(168, 330), (196, 284), (250, 262), (340, 254), (420, 262), (452, 300), (300, 330)], (40, 41, 45), 0.3)
    bridge = Mask(spline([(372, 270), (430, 265), (512, 264), (594, 265), (652, 270), (660, 330), (364, 330)]))
    art.part(bridge, rounded(bridge, 10, 10, 3), (24, 25, 28), 0.7, 60, 0.3)
    outline = spline(whole([(512, 283), (610, 281), (690, 278), (770, 288), (836, 318), (884, 378), (920, 470), (948, 580),
        (964, 690), (962, 780), (934, 842), (888, 856), (842, 832), (802, 780), (762, 722), (714, 686), (640, 674), (512, 672)]))
    shell = body(art, outline)
    # The grips' fine texture starts at a soft edge on each side.
    for side in ([(140, 384), (196, 470), (214, 590), (214, 700), (226, 770)],):
        for points in (side, mirror(side)):
            art.line(points, 1.4, 0.32, 0.08, shell)
    spots.update(lt=(296, 246), rt=(728, 246), lb=(262, 276), rb=(762, 276), l3=(258, 412), r3=(648, 562), view=(446, 412), menu=(578, 412))
    cluster(spots, CROSS, 382, 562, 44)
    cluster(spots, FACE, 770, 412, 58)
    art.stick(*spots["l3"], 52)
    art.stick(*spots["r3"], 52)
    art.dpad(382, 562, 54, 34, (44, 45, 50), 0.5, dish=78)
    faces(art, spots, letters("Y", "B", "A", "X", {"top": YELLOW, "right": RED, "bottom": GREEN, "left": BLUE}), 29)
    # The big round button, a plain lit ring where the maker's sign would be.
    art.button(512, 336, 33, (52, 53, 58), None, 0.4)
    art.light(circle(512, 336, 17) + circle(512, 336, 17)[:1], 4, (225, 235, 255), 6)
    for x, mark in ((446, windows_mark), (578, lines_mark)):
        art.button(x, 412, 16, (36, 37, 41), None, 0.35)
        mark(art, x, 412, 7)
    art.key(box(512, 455, 32, 18, 9), (36, 37, 41), 3)
    return art, spots


def dualshock4():
    """The DualShock 4: a round plate under the cross and the shapes, the sticks low and level."""
    art, spots = Art(), {}
    shoulders(art,
        [(150, 300), (156, 250), (186, 236), (240, 236), (268, 252), (272, 300)],
        [(140, 320), (148, 276), (184, 256), (244, 256), (278, 274), (284, 320)])
    outline = spline(whole([(512, 271), (668, 271), (712, 268), (770, 264), (836, 272), (892, 306), (928, 372), (950, 470),
        (966, 590), (972, 700), (962, 790), (930, 844), (880, 852), (836, 822), (806, 760), (780, 700), (750, 640), (700, 610), (512, 606)]))
    humps = [circle(364, 520, 90), circle(660, 520, 90)]
    mask = Mask(outline, *humps, soften=7)
    art.shadow(mask, -3, 4, 0.5)
    art.part(mask, moulded(mask, 44, 74, 13), BLACK, 0.13, 14, 0.42, 0.07)
    # The lower half of each grip is a piece of its own.
    for points in ([(60, 716), (110, 748), (170, 744), (226, 716)],):
        art.line(points, 1.4, 0.4, 0.09, mask)
        art.line(mirror(points), 1.4, 0.4, 0.09, mask)
    spots.update(lt=(212, 246), rt=(812, 246), lb=(204, 272), rb=(820, 272), l3=(364, 520), r3=(660, 520), view=(326, 316), menu=(698, 316))
    cluster(spots, CROSS, 222, 402, 52)
    cluster(spots, FACE, 802, 402, 62)
    for x in (222, 802):
        plate = Mask(circle(x, 402, 104)).inside(mask)
        art.groove(plate, 1.2, 0.5, 0.12)
        art.part(plate, -rounded(plate, 10, 4), (27, 28, 31), 0.12, 24, 0.1)
    split_pad(art, 222, 402, 24, 74, 21, (45, 46, 51))
    faces(art, spots, PS_MARKS, 31, (30, 31, 35))
    art.pad(spline([(368, 270, 0), (656, 270, 0), (654, 400), (642, 414), (382, 414), (370, 400)], 12), (38, 39, 43), shine=0.12)
    art.light([(400, 263), (624, 263)], 3, (70, 130, 255), 5)
    for spot in ("view", "menu"):
        art.key(box(*spots[spot], 20, 42, 10), (36, 37, 41), 4)
    dots(art, [(x, y) for y, row in ((446, (-30, -10, 10, 30)), (460, (-20, 0, 20)), (474, (-30, -10, 10, 30))) for x in (512 + d for d in row)], 4.2)
    for x in (364, 660):
        ring = Mask(circle(x, 520, 84))
        art.groove(ring, 1.2, 0.35, 0.1)
        art.part(ring, rounded(ring, 16, 7), (40, 41, 45), 0.14, 18, 0.2)
    art.stick(*spots["l3"], 55, 70, (50, 51, 55))
    art.stick(*spots["r3"], 55, 70, (50, 51, 55))
    art.button(512, 536, 19, (30, 31, 35), None, 0.4)
    art.light([(490, 590), (534, 590)], 3, (200, 205, 215), 3)
    return art, spots


def split_pad(art, x, y, near, far, half, colour, marks=None, shine=0.4):
    """The PlayStation cross: four keys, each pointed towards the middle."""
    for turn in range(4):
        points = []
        for px, py in ((0, -near), (half, -near - half * 0.95), (half, -far + 5), (half - 6, -far), (-half + 6, -far), (-half, -far + 5), (-half, -near - half * 0.95)):
            for _ in range(turn):
                px, py = -py, px
            points.append((x + px, y + py))
        key = Mask(points, soften=2)
        art.shadow(key, 4, 4, 0.6)
        art.groove(key, 2.2, 0.85, 0.16)
        art.part(key, rounded(key, 8, 7), colour, shine, 36, 0.35)
        if marks:
            dx, dy = ((0, -1), (1, 0), (0, 1), (-1, 0))[turn]
            q, c = 5.5, (near + far) / 2 + 9
            cx, cy = x + dx * c, y + dy * c
            art.lay(Mask([(cx + dx * q, cy + dy * q), (cx - dx * q * 0.6 - dy * q, cy - dy * q * 0.6 - dx * q), (cx - dx * q * 0.6 + dy * q, cy - dy * q * 0.6 + dx * q)]), marks, 0.85, on=True)


def dualsense(white=False):
    """The DualSense: a white (or black) shell over a black middle that runs down inside the grips."""
    shell, keys, print_, knobs = ((190, 193, 202), (190, 193, 202), (92, 97, 109), (194, 197, 206)) if white else (
        (52, 54, 60), (38, 39, 44), (214, 218, 226), (32, 33, 38))
    art, spots = Art(), {}
    shoulders(art,
        [(172, 300), (178, 250), (206, 236), (268, 236), (292, 252), (296, 300)],
        [(158, 320), (170, 274), (206, 255), (272, 252), (304, 268), (308, 320)], (52, 53, 58), 0.35)
    outline = spline(whole([(512, 256), (640, 257), (694, 262), (760, 254), (824, 264), (878, 298), (916, 372), (944, 480), (962, 610),
        (962, 720), (944, 800), (908, 846), (846, 874, 0), (818, 838), (790, 760), (762, 690), (728, 644), (676, 632), (512, 632)]))
    black = body(art, outline, (40, 41, 46), 44, 76, 12)
    side = [(330, 256), (260, 252), (200, 264), (146, 298), (108, 372), (80, 480), (62, 610), (62, 720), (80, 800), (116, 846),
        (150, 862, 0), (166, 770), (206, 668), (262, 580), (306, 505), (330, 440), (350, 412, 0), (336, 340)]
    for points in (side, mirror(side)):
        half = Mask(spline(points)).inside(black)
        art.shadow(half, 3, 4, 0.55)
        art.groove(half, 1.6, 0.7, 0.12)
        art.part(half, moulded(half, 34, 40, 10), shell, 0.07 if white else 0.12, 14, 0.05 if white else 0.34, 0.05)
        gx, gy = half.grid()
        # (darker towards the feet, so a white one sits in a dark window)
        art.lay(half.copy(half.a * np.clip((gy - 420) / 520, 0, 1)), (40, 46, 62), 0.42 if white else 0.1, on=True)
    spots.update(lt=(232, 246), rt=(792, 246), lb=(224, 270), rb=(800, 270), l3=(386, 512), r3=(638, 512), view=(314, 304), menu=(710, 304))
    cluster(spots, CROSS, 226, 392, 50)
    cluster(spots, FACE, 798, 392, 60)
    lit = [(338, 268), (344, 330), (356, 396), (368, 416)]
    for points in (lit, mirror(lit)):
        art.light(spline(points, 10)[:31], 5, (60, 120, 255), 8)
    art.pad(spline([(350, 256, 0), (674, 256, 0), (666, 330), (650, 404), (632, 420), (392, 420), (374, 404), (358, 330)], 12), shell, sunk=False, shine=0.05)
    split_pad(art, 226, 392, 22, 73, 21, keys, print_, 0.25 if white else 0.45)
    faces(art, spots, {spot: shape(name, print_) for spot, name in (("top", "triangle"), ("right", "circle"), ("bottom", "cross"), ("left", "square"))},
        30, knobs, 0.4)
    for spot in ("view", "menu"):
        art.key(box(*spots[spot], 18, 38, 9), keys, 4)
    dots(art, [(x, y) for y, row in ((448, (-34, -17, 0, 17, 34)), (464, (-26, -9, 9, 26))) for x in (512 + d for d in row)], 4.6)
    art.stick(*spots["l3"], 56, 72, (48, 49, 54))
    art.stick(*spots["r3"], 56, 72, (48, 49, 54))
    art.button(512, 516, 18, (30, 31, 36), None, 0.4)
    art.key(box(512, 566, 40, 12, 6), (120, 124, 134), 3)
    return art, spots


def switch_pro():
    """The Switch Pro Controller: a smoky face, darker grips set in at a slant, big sticks."""
    art, spots = Art(), {}
    shoulders(art,
        [(150, 330), (170, 270), (214, 244), (300, 236), (356, 250), (360, 310)],
        [(136, 350), (164, 290), (220, 263), (320, 252), (390, 260), (396, 320)], (36, 37, 41))
    outline = spline(whole([(512, 266), (660, 266), (752, 270), (826, 288), (880, 332), (918, 410), (944, 520), (960, 640), (962, 750), (944, 834),
        (900, 866), (848, 842), (806, 778), (766, 716), (716, 690), (512, 688)]))
    shell = body(art, outline, (62, 64, 71), 44, 74, 13, 0.16, 18)
    grip = [(40, 380, 0), (110, 420, 0), (160, 520), (212, 612), (262, 700, 0), (262, 900, 0), (30, 900, 0)]
    for points in (grip, mirror(grip)):
        side = Mask(spline(points)).inside(shell)
        art.lay(side, (14, 15, 18), 0.60, on=True)
        # Fine pinpricks, thinning out towards the seam.
        xs = np.arange(48, 280, 11)
        for i, y in enumerate(np.arange(430, 860, 9.5)):
            for x in xs + (i % 2) * 5.5:
                px = x if points is grip else 1024 - x
                if (side.a * side.at(Mask(circle(px, y, 1.2)))).sum() > 8:
                    art.lay(Mask(circle(px, y, 1.15)), (190, 195, 205), 0.17, on=True)
        art.line([p[:2] for p in points[1:5]], 2, 0.75, 0.2, shell)
    face = Mask(spline(whole([(512, 284), (740, 286), (820, 310), (868, 372), (884, 428), (838, 530), (790, 616), (752, 672), (512, 674)]))).inside(shell)
    gx, gy = face.grid()
    art.lay(face.copy(face.a * np.clip(1 - (gy - 284) / 260, 0, 1)), (255, 255, 255), 0.07, on=True)
    spots.update(lt=(246, 246), rt=(778, 246), lb=(230, 278), rb=(794, 278), l3=(226, 410), r3=(634, 548), view=(398, 348), menu=(626, 348))
    cluster(spots, CROSS, 380, 548, 48)
    cluster(spots, FACE, 780, 410, 68, 58)
    art.stick(*spots["l3"], 56, 80, (48, 49, 54))
    art.stick(*spots["r3"], 56, 80, (48, 49, 54))
    art.dpad(380, 548, 64, 42, (38, 39, 43), 0.35, marks=(150, 154, 164))
    faces(art, spots, letters("X", "A", "B", "Y"), 33, (40, 41, 46), 0.4)
    for spot in ("view", "menu"):
        x, y = spots[spot]
        art.button(x, y, 19, (38, 39, 44), None, 0.3)
        art.stroke([(x - 8, y), (x + 8, y)], 3, INK, 0.9)
        if spot == "menu":
            art.stroke([(x, y - 8), (x, y + 8)], 3, INK, 0.9)
    art.key(box(444, 414, 30, 30, 5), (38, 39, 44), 4)
    art.stroke(circle(444, 414, 7), 2, INK, 0.7, closed=True)
    art.button(580, 414, 18, (38, 39, 44), None, 0.3)
    art.stroke([(572, 415), (580, 407), (588, 415)], 2.4, INK, 0.8)
    art.stroke([(574.5, 415), (574.5, 421), (585.5, 421), (585.5, 415)], 2.2, INK, 0.8)
    return art, spots


def handheld(art, left, colour, bezel, top, bottom, width=40, height=54, seams=()):
    """A handheld's two halves with the ends of its screen between them: most of the screen is left out
    (break_middle), so the buttons are drawn as big as on a pad."""
    outline = [p for p in left] + mirror(left)[::-1]
    shell = Mask(spline(outline))
    art.part(shell, moulded(shell, width, height, 11), colour, 0.13, 14, 0.42, 0.07)
    for points in seams:
        art.line(points, 1.7, 0.6, 0.12, shell)
        art.line(mirror(points), 1.7, 0.6, 0.12, shell)
    glass = Mask(box(512, (top + bottom) / 2, 1024 - 2 * bezel, bottom - top, 10))
    art.groove(glass, 2, 0.9, 0.2)
    art.part(glass, rounded(glass, 3, 1.5), (13, 14, 17), 0.0, 40, 0.2)
    gx, gy = glass.grid()
    # The picture on the screen: a dusk glow, dim enough to stay behind the buttons.
    screen = Mask(box(512, (top + bottom) / 2, 1024 - 2 * bezel - 36, bottom - top - 36, 3))
    sx, sy = screen.grid()
    t = np.clip((sy - top) / (bottom - top), 0, 1)[..., None]
    glow = np.array([24, 34, 58]) * (1 - t) + np.array([66, 48, 52]) * t
    art.lay(screen, glow, on=True)
    sheen = np.clip(1 - np.abs((gx - bezel) + (gy - top) * 0.45 - 90) / 60, 0, 1)
    art.lay(glass.copy(glass.a * sheen), (255, 255, 255), 0.05, on=True)
    return shell


def break_middle(art, gap=22, slant=0.10):
    """Cuts a slanted gap through the screen: the sign that a piece of its width is left out."""
    size = art.a.shape[1]
    x = (np.arange(size, dtype=np.float32) + 0.5) / size * 1024
    away = np.abs(x[None, :] - 512 + (x[:, None] - 556) * slant) - gap / 2
    keep = np.clip(away * size / 1024 + 0.5, 0, 1)
    edge = np.clip(1 - np.abs(away - 1) / 1.2, 0, 1) * (away > 0)
    art.rgb += (edge * art.a)[..., None] * 0.22
    art.a *= keep
    art.rgb *= keep[..., None]


def steam_deck():
    """The Steam Deck: cross, stick and trackpad in each half, its screen between."""
    art, spots = Art(), {}
    shoulders(art,
        [(92, 300), (110, 252), (160, 236), (250, 234), (300, 246), (306, 290)],
        [(76, 320), (92, 272), (140, 247), (240, 243), (318, 246), (322, 290)], (38, 39, 43))
    left = [(400, 255, 0), (240, 255), (150, 260), (92, 292), (62, 356), (56, 470), (58, 620), (66, 730), (98, 810), (160, 852), (250, 860), (400, 862, 0)]
    seams = [[(50, 472), (128, 474), (154, 500), (160, 600), (186, 690), (256, 780), (318, 870)]]
    shell = handheld(art, left, (45, 46, 50), 396, 280, 838, 40, 54, seams)
    spots.update(lt=(196, 246), rt=(828, 246), lb=(118, 268), rb=(906, 268), l3=(310, 374), r3=(714, 374), view=(236, 296), menu=(788, 296),
        p1=(92, 640), p2=(932, 640), p3=(100, 730), p4=(924, 730))
    cluster(spots, CROSS, 152, 356, 40)
    cluster(spots, FACE, 872, 356, 46)
    for x in (310, 714):
        art.lay(Mask(circle(x, 374, 74)).inside(shell), (0, 0, 0), 0.16, on=True)
        art.stick(x, 374, 45, 58, (46, 47, 51))
    art.dpad(152, 356, 56, 37, (30, 31, 35), 0.6)
    faces(art, spots, letters("Y", "B", "A", "X"), 24, (30, 31, 35), 0.6)
    for x, mark in ((236, windows_mark), (788, lines_mark)):
        art.key(box(x, 296, 44, 20, 10), (36, 37, 41), 4)
        mark(art, x, 296, 6)
    for x in (286, 738):
        art.pad(box(x, 556, 164, 164, 20))
    for x in (330, 694):
        art.key(box(x, 678, 78, 32, 16), (38, 39, 43), 5)
    art.stroke(circle(330, 678, 8), 2.6, INK, 0.8, closed=True)
    dots(art, [(682, 678), (694, 678), (706, 678)], 2.8, (226, 229, 235))
    for row, starts in enumerate(((292, 322, 352), (304, 334, 364), (320, 350))):
        for x in starts:
            for px in (x, 1024 - x):
                art.lay(Mask(box(px, 728 + row * 17, 22, 6, 3)), (6, 6, 8), 0.95, on=True)
    back_keys(art, spots, ("p1", "p2", "p3", "p4"), 26, 58)
    break_middle(art)
    return art, spots


def back_keys(art, spots, names, w, h, turn=0):
    """The back buttons, as marks on the grips: a thin outline, since they sit on the other side."""
    for name in names:
        x, y = spots[name]
        side = turn if x < 512 else -turn
        art.lay(Mask(box(x, y, w, h, w / 2, side)), (0, 0, 0), 0.28, on=True)
        art.stroke(box(x, y, w, h, w / 2, side), 1.8, (176, 182, 194), 0.55, closed=True)


def steam_controller():
    """The 2026 Steam Controller: two level sticks, a turned trackpad under each, short wide grips."""
    art, spots = Art(), {}
    shoulders(art,
        [(172, 300), (184, 256), (214, 238), (290, 236), (314, 248), (318, 300)],
        [(150, 330), (176, 282), (224, 258), (300, 250), (326, 262), (330, 310)], (60, 62, 67), 0.5)
    outline = spline(whole([(512, 256), (640, 257), (740, 264), (816, 284), (856, 318), (884, 400), (914, 520), (940, 640), (950, 740),
        (936, 830), (892, 874), (836, 876), (796, 842), (774, 786), (736, 752), (512, 750)]))
    shell = body(art, outline, (46, 47, 51), 46, 72, 13)
    inner = Mask(spline(whole([(512, 462), (690, 464), (764, 478), (800, 530), (822, 630), (812, 712), (770, 770), (512, 790)]))).inside(shell)
    art.lay(inner, (0, 0, 0), 0.26, on=True)
    art.line([(700, 464), (764, 478), (800, 530), (822, 630), (820, 700)], 1.4, 0.3, 0.1, shell)
    art.line(mirror([(700, 464), (764, 478), (800, 530), (822, 630), (820, 700)]), 1.4, 0.3, 0.1, shell)
    spots.update(lt=(248, 246), rt=(776, 246), lb=(220, 272), rb=(804, 272), l3=(384, 446), r3=(640, 446), view=(350, 322), menu=(674, 322),
        p1=(122, 650), p2=(902, 650), p3=(136, 746), p4=(888, 746))
    cluster(spots, CROSS, 236, 380, 48)
    cluster(spots, FACE, 788, 380, 52)
    for x, turn in ((344, 6), (680, -6)):
        art.pad(box(x, 618, 190, 190, 24, turn))
    art.stick(*spots["l3"], 51, 66, (46, 47, 51))
    art.stick(*spots["r3"], 51, 66, (46, 47, 51))
    art.dpad(236, 380, 66, 42, (28, 29, 33), 0.7)
    faces(art, spots, letters("Y", "B", "A", "X"), 28, (28, 29, 33), 0.65)
    for x, mark in ((350, windows_mark), (674, lines_mark)):
        art.key(box(x, 322, 54, 24, 12), (34, 35, 39), 5)
        mark(art, x, 322, 7)
    art.button(512, 384, 27, (40, 41, 46), None, 0.35)
    art.stroke(circle(512, 384, 11), 3, INK, 0.85, closed=True)
    art.light([(512, 318), (512.5, 318)], 6, (235, 240, 255), 6)
    art.key(box(512, 618, 74, 32, 16), (34, 35, 39), 5)
    dots(art, [(496, 618), (512, 618), (528, 618)], 3, (226, 229, 235))
    back_keys(art, spots, ("p1", "p2", "p3", "p4"), 28, 64, 6)
    return art, spots


def legion_go_s():
    """The Legion Go S (its places read off Lenovo's own guide to it; the Legion Go 2 is laid out another
    way): View and Steam left of the screen, Menu and "..." right of it, a lit ring round each stick,
    its two back buttons behind the space between the stick and the cross, or the stick and A."""
    art, spots = Art(), {}
    shoulders(art,
        [(128, 310), (150, 262), (200, 240), (286, 235), (318, 246), (322, 290)],
        [(116, 340), (142, 286), (196, 258), (290, 245), (330, 250), (334, 300)], (40, 39, 45))
    left = [(400, 256, 0), (330, 257), (250, 268), (176, 292), (120, 340), (92, 420), (76, 540), (76, 650), (98, 740), (146, 806), (216, 846), (300, 858), (400, 860, 0)]
    seams = [[(98, 398), (150, 446), (192, 494), (200, 540), (200, 640), (222, 700), (284, 786), (344, 868)]]
    handheld(art, left, (56, 54, 62), 396, 284, 834, 44, 62, seams)
    spots.update(lt=(222, 246), rt=(802, 246), lb=(180, 276), rb=(844, 276), l3=(241, 403), r3=(721, 547), view=(345, 369), menu=(679, 369),
        p1=(300, 472), p2=(724, 472))
    cluster(spots, CROSS, 280, 547, 44)
    cluster(spots, FACE, 792, 404, 48)
    for x, turn in ((292, -8), (732, 8)):  # Y1 and Y2, seen through the shell; the cross and the stick cover their feet
        art.lay(Mask(box(x, 499, 74, 92, 12, turn)), (0, 0, 0), 0.3, on=True)
        art.stroke(box(x, 499, 74, 92, 12, turn), 1.8, (176, 182, 194), 0.6, closed=True)
    for spot in ("l3", "r3"):
        art.stick(*spots[spot], 40, 48, (42, 42, 47), ring=((84, 110, 255), (206, 70, 255)))
    art.dpad(280, 547, 55, 38, (38, 38, 43), 0.4, dish=63)
    faces(art, spots, letters("Y", "B", "A", "X"), 25, (32, 32, 37), 0.5)
    for x, y, turn in ((345, 324, 38), (345, 369, 38), (679, 324, -38), (679, 369, -38)):
        art.key(box(x, y, 34, 16, 8, turn), (34, 34, 39), 4)
    windows_mark(art, 316, 359, 7, cover=0.7)
    art.stroke(circle(316, 314, 6), 2, INK, 0.7, closed=True)
    lines_mark(art, 709, 359, 7, cover=0.7)
    dots(art, [(702, 314), (709, 314), (716, 314)], 1.9, (200, 203, 210))
    art.pad(box(721, 660, 54, 54, 8))
    grille = [(240, 706), (292, 706), (337, 751), (337, 803), (298, 803), (240, 745)]
    for side in (Mask(grille), Mask(mirror(grille))):
        gx, gy = side.grid()
        holes = np.clip(2.2 - np.hypot((gx + gy) % 11 - 5.5, (gx - gy) % 11 - 5.5) / 1.4, 0, 1)
        art.lay(side.copy(side.a * holes), (6, 6, 9), 0.9, on=True)
    break_middle(art)
    return art, spots


def legion_go_2():
    """The Legion Go 2 (its places read off Lenovo's own guide to it): two narrow controllers clipped to a
    tall screen, Desktop and Page low on the left, a big trackpad, M1 and M2 on the right edge."""
    art, spots = Art(), {}
    shoulders(art,
        [(170, 330), (196, 282), (250, 256), (318, 238), (344, 240), (346, 300)],
        [(156, 370), (166, 330), (206, 298), (270, 272), (336, 250), (350, 254), (350, 320)], (34, 35, 39))
    for y in (451, 564):
        side = Mask(box(872, y, 24, 90, 8))
        art.part(side, rounded(side, 7, 7), (60, 61, 66), 0.5, 30, 0.5)
    left = [(420, 259, 0), (350, 259, 0), (262, 290), (190, 324), (160, 366), (150, 440), (149, 580), (158, 690), (178, 762), (214, 808), (282, 836), (350, 861, 0), (420, 861, 0)]
    shell = handheld(art, left, (46, 47, 51), 364, 274, 846, 34, 48)
    for x in (350, 674):  # where each controller comes off
        art.line([(x, 256), (x, 864)], 3, 0.8, 0.2, shell, soft=False)
    # Y1, Y2 (left) and Y3, M3 (right) are on the back; each one's line ends on the part no other button covers.
    spots.update(lt=(254, 262), rt=(770, 262), lb=(204, 304), rb=(820, 304), l3=(237, 387), r3=(746, 518), view=(323, 354), menu=(700, 354),
        p1=(334, 568), p2=(687, 533), p3=(312, 666), p4=(816, 548))
    cluster(spots, CROSS, 281, 518, 40)
    cluster(spots, FACE, 789, 387, 41, 39)
    for x, y in ((313, 533), (313, 642), (711, 533), (804, 531)):
        art.lay(Mask(box(x, y, 59, 82, 13)), (0, 0, 0), 0.3, on=True)
        art.stroke(box(x, y, 59, 82, 13), 1.8, (176, 182, 194), 0.6, closed=True)
    for spot in ("l3", "r3"):
        art.stick(*spots[spot], 37, 44, (42, 42, 46), ring=((84, 110, 255), (206, 70, 255)))
    art.dpad(281, 518, 49, 34, (32, 33, 37), 0.45, dish=56)
    faces(art, spots, letters("Y", "B", "A", "X"), 21, (28, 29, 33), 0.55)
    for x, y, turn in ((323, 306, 42), (323, 354, 42), (700, 306, -42), (700, 354, -42)):
        art.key(box(x, y, 34, 15, 7, turn), (30, 31, 35), 4)
    for y in (629, 686):
        art.key(box(281, y, 38, 17, 8), (30, 31, 35), 4)
    art.stroke(circle(297, 297, 5.5), 1.8, INK, 0.6, closed=True)
    windows_mark(art, 297, 343, 6, cover=0.65)
    art.stroke(circle(727, 297, 5.5), 1.8, INK, 0.6, closed=True)
    lines_mark(art, 727, 343, 6, cover=0.65)
    art.pad(box(746, 642, 110, 110, 8))
    break_middle(art)
    return art, spots


PADS = {"Xbox": xbox, "DS4": dualshock4, "DS5": dualsense, "Switch": switch_pro, "Deck": steam_deck,
    "SteamController": steam_controller, "LegionGoS": legion_go_s, "LegionGo2": legion_go_2}


def make(name, folder, png):
    art, spots = PADS[name]()
    image = art.finish()
    ink = image.getchannel("A").point(lambda a: 255 if a > 40 else 0).getbbox()
    if ink[0] < CROP[0] or ink[1] < CROP[1] or ink[2] > CROP[2] or ink[3] > CROP[3]:
        raise SystemExit(f"{name} leaves the part the screens show: {ink}, {CROP}")
    if png:
        image.save(Path(folder) / f"{name}.png")
    else:
        save_blp(image, Path(folder) / f"{name}.blp")
    return f"{name}: " + ", ".join(f"{spot} = {{ {x}, {y} }}" for spot, (x, y) in spots.items())


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("names", nargs="*", metavar="NAME", help="which: " + ", ".join(PADS))
    ask.add_argument("--png", metavar="DIR", help="write PNG files there instead")
    args = ask.parse_args()
    names = args.names or list(PADS)
    with ProcessPoolExecutor(3) as pool:
        for line in pool.map(make, names, [args.png or OUT] * len(names), [bool(args.png)] * len(names)):
            print(line)


if __name__ == "__main__":
    main()
