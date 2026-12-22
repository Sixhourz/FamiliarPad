"""The brush behind tools/draw_controllers.py: draws a controller out of parts, each a flat shape
given a height, lit by the same two lamps, so every picture looks like one of a set. Nothing here
knows a controller by name.

All places and sizes are in pixels of the 1024 x 1024 picture; the drawing is done at twice that and
made smaller at the end. Needs Pillow, numpy and scipy.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

SIZE = 1024
S = 2  # drawn at twice the picture's size

KEY = np.array([-0.38, -0.66, 0.65])   # the main lamp: above, a little to the left
FILL = np.array([0.70, 0.10, 0.70])    # a weak one from the right
KEY, FILL = KEY / np.linalg.norm(KEY), FILL / np.linalg.norm(FILL)


def blur(array, sigma):
    """A soft blur; a wide one is worked out on a smaller copy, which looks the same."""
    sigma *= S
    step = max(1, int(sigma // 6))
    if step == 1:
        return ndimage.gaussian_filter(array, sigma)
    h, w = array.shape
    H, W = -(-h // step) * step, -(-w // step) * step
    small = np.pad(array, ((0, H - h), (0, W - w)), mode="edge").reshape(H // step, step, W // step, step).mean((1, 3))
    small = ndimage.gaussian_filter(small, sigma / step)
    return ndimage.zoom(small, step, order=1, grid_mode=True, mode="nearest")[:h, :w]


# Shapes: lists of points.

def spline(points, steps=24):
    """A closed smooth line through the points (a centripetal Catmull-Rom curve: no loops). A point
    given as (x, y, 0) is a corner."""
    out, n = [], len(points)
    P = [np.array(p[:2], float) for p in points]
    corner = [len(p) > 2 for p in points]
    for i in range(n):
        p1, p2 = P[i], P[(i + 1) % n]
        p0 = 2 * p1 - p2 if corner[i] else P[i - 1]
        p3 = 2 * p2 - p1 if corner[(i + 1) % n] else P[(i + 2) % n]
        t = [0.0]
        for a, b in ((p0, p1), (p1, p2), (p2, p3)):
            t.append(t[-1] + max(np.linalg.norm(b - a), 1e-6) ** 0.5)
        for u in np.linspace(t[1], t[2], steps, endpoint=False):
            a1 = (t[1] - u) / (t[1] - t[0]) * p0 + (u - t[0]) / (t[1] - t[0]) * p1
            a2 = (t[2] - u) / (t[2] - t[1]) * p1 + (u - t[1]) / (t[2] - t[1]) * p2
            a3 = (t[3] - u) / (t[3] - t[2]) * p2 + (u - t[2]) / (t[3] - t[2]) * p3
            b1 = (t[2] - u) / (t[2] - t[0]) * a1 + (u - t[0]) / (t[2] - t[0]) * a2
            b2 = (t[3] - u) / (t[3] - t[1]) * a2 + (u - t[1]) / (t[3] - t[1]) * a3
            out.append(tuple((t[2] - u) / (t[2] - t[1]) * b1 + (u - t[1]) / (t[2] - t[1]) * b2))
    return out


def mirror(points):
    """The same points on the other side of the picture's middle."""
    return [(SIZE - p[0],) + tuple(p[1:]) for p in points]


def whole(right):
    """A closed outline from its right half, listed from the top middle to the bottom middle."""
    inner = [p for p in right if p[0] != SIZE / 2]
    return right + mirror(inner)[::-1]


def circle(x, y, r, ry=None):
    ry = ry or r
    return [(x + r * math.cos(a), y + ry * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 160, endpoint=False)]


def box(x, y, w, h, r, turn=0):
    """A box with round corners, centred on x, y, turned by so many degrees."""
    r = min(r, w / 2, h / 2)
    out, c, s = [], math.cos(math.radians(turn)), math.sin(math.radians(turn))
    for cx, cy, a0 in ((w / 2 - r, -h / 2 + r, -90), (w / 2 - r, h / 2 - r, 0), (-w / 2 + r, h / 2 - r, 90), (-w / 2 + r, -h / 2 + r, 180)):
        for a in np.radians(np.linspace(a0, a0 + 90, 16)):
            px, py = cx + r * math.cos(a), cy + r * math.sin(a)
            out.append((x + px * c - py * s, y + px * s + py * c))
    return out


class Mask:
    """How much of each pixel a shape covers, for the part of the picture round the shape."""

    def __init__(self, *shapes, pad=6, soften=0):
        pad += 2 * soften
        xs = [p[0] for shape in shapes for p in shape]
        ys = [p[1] for shape in shapes for p in shape]
        self.x0, self.y0 = max(0, int((min(xs) - pad) * S)), max(0, int((min(ys) - pad) * S))
        x1, y1 = min(SIZE * S, int((max(xs) + pad) * S) + 1), min(SIZE * S, int((max(ys) + pad) * S) + 1)
        w, h = x1 - self.x0, y1 - self.y0
        image = Image.new("L", (w * 2, h * 2))
        d = ImageDraw.Draw(image)
        for shape in shapes:
            d.polygon([((x * S - self.x0) * 2, (y * S - self.y0) * 2) for x, y in shape], fill=255)
        self.a = np.asarray(image.reduce(2), np.float32) / 255
        if soften:  # rounds every corner, inner ones too
            self.a = np.clip((blur(self.a, soften) - 0.5) * soften * S * 1.6 + 0.5, 0, 1)

    def copy(self, a):
        out = object.__new__(Mask)
        out.x0, out.y0, out.a = self.x0, self.y0, a.astype(np.float32)
        return out

    def at(self, other):
        """The other shape's cover, on this shape's part of the picture."""
        out = np.zeros_like(self.a)
        dy, dx = other.y0 - self.y0, other.x0 - self.x0
        h, w = other.a.shape
        y0, x0, y1, x1 = max(0, dy), max(0, dx), min(out.shape[0], dy + h), min(out.shape[1], dx + w)
        if y1 > y0 and x1 > x0:
            out[y0:y1, x0:x1] = other.a[y0 - dy:y1 - dy, x0 - dx:x1 - dx]
        return out

    def inside(self, other):
        return self.copy(self.a * self.at(other))

    def without(self, other):
        return self.copy(self.a * (1 - self.at(other)))

    def grid(self):
        """Each pixel's place in the picture."""
        h, w = self.a.shape
        return np.meshgrid((np.arange(w) + self.x0 + 0.5) / S, (np.arange(h) + self.y0 + 0.5) / S)

    def depth(self, even=0.8):
        """How far inside the shape each pixel is (evened out: an edge's tiny steps would show as
        ribs once lit)."""
        room = int(3 * even * S) + 2
        inside = np.pad(self.a, room) > 0.5
        d = np.where(inside, ndimage.distance_transform_edt(inside) - 0.5, 0.5 - ndimage.distance_transform_edt(~inside)) / S
        return np.clip(blur(d.astype(np.float32), even)[room:-room, room:-room], 0, None)


# Heights, in picture pixels.

def rounded(mask, width, height=None, even=0.8):
    """Flat on top, a quarter-round edge."""
    t = np.clip(mask.depth(even) / width, 0, 1)
    return (height or width) * np.sqrt(np.clip(1 - (1 - t) ** 2, 0, 1))


def moulded(mask, width, height, smooth):
    """A hand-filling body: rolls over at the edge and flattens slowly towards the middle."""
    d = mask.depth(5)
    h = height * (1 - np.exp(-d / width))
    weight = blur((mask.a > 0.5).astype(np.float32), smooth)
    soft = blur(h, smooth) / np.maximum(weight, 1e-3)
    keep = np.clip(d / (2.5 * smooth), 0, 1)
    return h * (1 - keep) + soft * keep


class Art:
    def __init__(self):
        self.rgb = np.zeros((SIZE * S, SIZE * S, 3), np.float32)  # already times the cover
        self.a = np.zeros((SIZE * S, SIZE * S), np.float32)
        self.taken = np.zeros((SIZE * S, SIZE * S), bool)  # where a part sits in the shell: a button, a stick, the screen
        self.noise = np.random.default_rng(7)

    def _part(self, mask):
        h, w = mask.a.shape
        return np.s_[mask.y0:mask.y0 + h, mask.x0:mask.x0 + w]

    def lay(self, mask, colour, cover=1.0, on=False):
        """Puts a colour on. on: only over what is drawn already (a shadow, a print)."""
        part = self._part(mask)
        a = mask.a * cover
        if on:
            a = a * self.a[part]
            self.rgb[part] = self.rgb[part] * (1 - (mask.a * cover)[..., None]) + np.asarray(colour, np.float32) / 255 * a[..., None]
            return
        self.rgb[part] = self.rgb[part] * (1 - a[..., None]) + np.asarray(colour, np.float32) / 255 * a[..., None]
        self.a[part] = self.a[part] * (1 - a) + a

    def shadow(self, mask, down=6, soft=6, strength=0.6, right=0):
        """The shadow a part throws on what lies under it."""
        grow = int((3 * soft + abs(down) + abs(right)) * S)
        big = np.pad(mask.a, grow)
        big = np.roll(blur(big, soft), (int(down * S), int(right * S)), (0, 1))
        y0, x0 = mask.y0 - grow, mask.x0 - grow
        cut = np.s_[max(0, -y0):big.shape[0] - max(0, y0 + big.shape[0] - SIZE * S), max(0, -x0):big.shape[1] - max(0, x0 + big.shape[1] - SIZE * S)]
        out = mask.copy(big[cut])
        out.y0, out.x0 = max(0, y0), max(0, x0)
        self.lay(out, (0, 0, 0), strength, on=True)

    def part(self, mask, height, colour, shine=0.25, tight=40, rim=0.25, grain=0.0, glow=1.0):
        """A solid part. shine and tight: how strong and how small its highlight is (rubber 0.1 / 10,
        gloss 0.8 / 90). rim: light caught on edges that turn away. grain: the plastic's texture."""
        if grain:
            height = height + ndimage.gaussian_filter(self.noise.standard_normal(mask.a.shape), 0.8).astype(np.float32) * grain
        gy, gx = np.gradient(height * S)
        length = np.sqrt(gx * gx + gy * gy + 1)
        nx, ny, nz = -gx / length, -gy / length, 1 / length
        key = np.clip(nx * KEY[0] + ny * KEY[1] + nz * KEY[2], 0, None)
        fill = np.clip(nx * FILL[0] + ny * FILL[1] + nz * FILL[2], 0, None)
        light = (0.30 - 0.16 * ny + 0.86 * key + 0.16 * fill) * glow
        half = KEY + (0, 0, 1)
        half = half / np.linalg.norm(half)
        spec = np.clip(nx * half[0] + ny * half[1] + nz * half[2], 0, None) ** tight * shine
        edge = np.clip(1 - nz, 0, 1) ** 2 * rim * (0.80 - 0.30 * ny)
        colour = np.asarray(colour, np.float32)
        out = colour * light[..., None] + 255 * (spec[..., None] * np.array([1, 1, 1.02]) + edge[..., None] * np.array([0.86, 0.93, 1.06]))
        self.lay(mask, np.clip(out, 0, 255))

    def take(self, mask):
        self.taken[self._part(mask)] |= mask.a > 0.5

    def free(self, mask):
        """Whether the shape lies on bare shell, touching no part."""
        return not self.taken[self._part(mask)][mask.a > 0.5].any()

    def groove(self, mask, width=2.5, dark=0.75, lip=0.16):
        """The gap round a part that sits in the shell: dark, with its lower lip catching light."""
        self.take(mask)
        grow = int(width * S) + 4
        big = np.pad(mask.a, grow)
        near = ndimage.distance_transform_edt(big < 0.5) / S
        ring = mask.copy(np.clip(width - near + 0.5, 0, 1))
        ring.x0, ring.y0 = mask.x0 - grow, mask.y0 - grow
        low = ring.copy(np.roll(ring.a, int(1.5 * S), 0))
        self.lay(low, (255, 255, 255), lip, on=True)
        self.lay(ring, (4, 4, 6), dark, on=True)

    def line(self, points, width=1.6, dark=0.6, light=0.13, inside=None, soft=True):
        """A seam between two pieces of shell, through the points."""
        if soft:
            points = spline(points, 20)[:20 * (len(points) - 1)] + [points[-1][:2]]
        def stroke(w, down):
            out = []
            for (x0, y0), (x1, y1) in zip(points, points[1:]):
                n = max(math.hypot(x1 - x0, y1 - y0), 1e-6)
                dx, dy = -(y1 - y0) / n * w / 2, (x1 - x0) / n * w / 2
                out.append([(x0 + dx, y0 + dy + down), (x1 + dx, y1 + dy + down), (x1 - dx, y1 - dy + down), (x0 - dx, y0 - dy + down)])
                out.append(circle(x1, y1 + down, w / 2))
            m = Mask(*out)
            return m.inside(inside) if inside else m
        self.lay(stroke(width, width * 0.9), (255, 255, 255), light, on=True)
        self.lay(stroke(width, 0), (0, 0, 0), dark, on=True)

    def text(self, words, x, y, size, colour, bold=1.0, cover=1.0):
        font = ImageFont.load_default(size * S * 2)
        image = Image.new("L", (int(size * len(words) * 4 * S), int(size * 4 * S)))
        ImageDraw.Draw(image).text((image.width / 2, image.height / 2), words, fill=255, font=font, anchor="mm",
            stroke_width=int(bold * S))
        l, t, r, b = image.getbbox()  # centred on the letters' own ink
        image = image.crop((l - 8, t - 8, r + 8, b + 8))
        image = image.resize((image.width // 4 * 2, image.height // 4 * 2), Image.LANCZOS)
        mask = object.__new__(Mask)
        mask.a = np.asarray(image, np.float32) / 255
        mask.x0, mask.y0 = int(x * S - image.width / 2), int(y * S - image.height / 2)
        self.lay(mask, colour, cover, on=True)

    def stroke(self, points, width, colour, cover=1.0, closed=False):
        """A printed line: a symbol on a button."""
        points = points + points[:1] if closed else points
        out = [circle(*points[0], width / 2)]
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            n = max(math.hypot(x1 - x0, y1 - y0), 1e-6)
            dx, dy = -(y1 - y0) / n * width / 2, (x1 - x0) / n * width / 2
            out += [[(x0 + dx, y0 + dy), (x1 + dx, y1 + dy), (x1 - dx, y1 - dy), (x0 - dx, y0 - dy)], circle(x1, y1, width / 2)]
        self.lay(Mask(*out), colour, cover, on=True)

    def light(self, points, width, colour, soft=7):
        """A thin lamp with its glow."""
        out = [circle(*points[0], width / 2)]
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            n = max(math.hypot(x1 - x0, y1 - y0), 1e-6)
            dx, dy = -(y1 - y0) / n * width / 2, (x1 - x0) / n * width / 2
            out += [[(x0 + dx, y0 + dy), (x1 + dx, y1 + dy), (x1 - dx, y1 - dy), (x0 - dx, y0 - dy)], circle(x1, y1, width / 2)]
        mask = Mask(*out, pad=3 * soft)
        halo = mask.copy(np.clip(blur(mask.a, soft) * 2.2, 0, 1))
        self.lay(halo, colour, 0.65, on=True)
        self.lay(mask, np.minimum(255, np.asarray(colour) * 0.55 + 125), 1, on=True)

    # The parts every controller has.

    def stick(self, x, y, r=50, well=None, colour=(46, 47, 51), ring=None, base=(30, 31, 34), dish=0.62):
        """A thumbstick from above, its cap r across the middle; ring: a lit ring round its well."""
        well = well or r * 1.36
        if ring:
            glow = Mask(circle(x, y, well + 9), pad=26)
            self.take(glow)
            gx, gy = glow.grid()
            t = np.clip((np.arctan2(gy - y, gx - x) / math.pi + 1) / 2, 0, 1)
            t = np.abs(2 * ((t + 0.12) % 1) - 1)[..., None]
            tint = np.asarray(ring[0]) * (1 - t) + np.asarray(ring[1]) * t
            self.lay(glow.copy(np.clip(blur(glow.a, 8) * 1.1, 0, 1)), tint, 0.4, on=True)
            self.lay(glow, np.minimum(255, tint * 0.8 + 45), on=True)
        hole = Mask(circle(x, y, well))
        self.groove(hole, 1.5, 0.6, 0.2)
        self.part(hole, -rounded(hole, well * 0.42, well * 0.5), base, 0.08, 12, 0.03)
        neck = Mask(circle(x, y, r * 0.93))
        self.shadow(neck, r * 0.16, r * 0.16, 0.8)
        cap = Mask(circle(x, y, r))
        self.lay(Mask(circle(x, y + r * 0.05, r * 1.02)), (10, 10, 12))
        gx, gy = cap.grid()
        t = np.hypot(gx - x, gy - y) / r
        lip = np.clip((t - dish) / (1 - dish), 0, 1)
        rise = r * 0.19 * np.sqrt(np.clip(1 - (2 * lip - 1) ** 2, 0, 1)) ** 0.9
        bowl = r * 0.10 * np.clip(t / dish, 0, 1) ** 2
        height = np.where(t < dish, bowl - r * 0.10, rise)
        turn = np.arctan2(gy - y, gx - x)
        height = height + 0.35 * np.sin(turn * 90) * np.clip((t - 0.86) / 0.05, 0, 1)  # the grippy rim
        self.part(cap, blur(height.astype(np.float32), 0.7), colour, 0.16, 16, 0.22, grain=0.05)

    def dpad(self, x, y, arm=52, w=34, colour=(40, 41, 45), shine=0.35, dish=None, r=6, marks=None):
        """A one-piece cross. dish: the round hollow it sits in."""
        if dish:
            hollow = Mask(circle(x, y, dish))
            self.groove(hollow, 1.4, 0.5, 0.16)
            self.part(hollow, -rounded(hollow, dish * 0.5, dish * 0.22), (36, 37, 41), 0.08, 14, 0.04)
        cross = Mask(box(x, y, 2 * arm, w, r), box(x, y, w, 2 * arm, r), soften=2)
        self.shadow(cross, 5, 5, 0.65)
        self.groove(cross, 2.2, 0.85, 0.14)
        gx, gy = cross.grid()
        t = np.clip(np.hypot(gx - x, gy - y) / arm, 0, 1)
        self.part(cross, rounded(cross, 6, 6) + 9 * t ** 2, colour, shine, 34, 0.35)
        if marks:
            for dx, dy in ((0, -1), (1, 0), (0, 1), (-1, 0)):
                cx, cy = x + dx * arm * 0.7, y + dy * arm * 0.7
                q = arm * 0.10
                tri = [(cx + dx * q, cy + dy * q), (cx - dx * q * 0.6 - dy * q, cy - dy * q * 0.6 - dx * q), (cx - dx * q * 0.6 + dy * q, cy - dy * q * 0.6 + dx * q)]
                self.lay(Mask(tri), marks, 0.8, on=True)

    def button(self, x, y, r=28, colour=(34, 35, 39), mark=None, shine=0.55, size=None):
        """A round button; mark(art, x, y, r) prints its letter or symbol, under the gloss."""
        dome = Mask(circle(x, y, r))
        self.shadow(dome, 5, 5, 0.6)
        self.groove(dome, 2.4, 0.9, 0.18)
        gx, gy = dome.grid()
        t = np.clip(np.hypot(gx - x, gy - y) / r, 0, 1)
        self.part(dome, 0.42 * r * np.sqrt(np.clip(1.12 - t ** 2.6, 0, None)), colour, shine, 60, 0.35)
        if mark:
            mark(self, x, y, r)
        shell = Mask(circle(x, y - r * 0.40, r * 0.66, r * 0.40)).inside(dome)
        gx, gy = shell.grid()
        fade = np.clip((y - r * 0.02 - gy) / (r * 0.78), 0, 1)
        self.lay(shell.copy(blur(shell.a, 1) * fade), (255, 255, 255), 0.20 * min(1, shine / 0.5), on=True)

    def key(self, shape, colour=(40, 41, 45), edge=4, shine=0.3):
        """A small flat button of any shape."""
        mask = Mask(shape)
        self.shadow(mask, 3, 3, 0.5)
        self.groove(mask, 2, 0.85, 0.16)
        self.part(mask, rounded(mask, edge), colour, shine, 40, 0.3)
        return mask

    def pad(self, shape, colour=(34, 35, 39), sunk=True, shine=0.06):
        """A touchpad: a flat panel with a soft sheen from the top."""
        mask = Mask(shape)
        self.groove(mask, 2.2, 0.85, 0.2)
        self.part(mask, rounded(mask, 5, -3 if sunk else 4), colour, shine, 20, 0.15, grain=0.03)
        gx, gy = mask.grid()
        top, bottom = min(p[1] for p in shape), max(p[1] for p in shape)
        self.lay(mask.copy(mask.a * np.clip(1 - (gy - top) / (bottom - top), 0, 1) ** 1.5), (255, 255, 255), 0.07, on=True)
        return mask

    def finish(self):
        """The picture at its own size, with the soft shadow it throws on the page."""
        under = np.roll(blur(self.a, 9), int(7 * S), 0) * 0.5
        rgb, a = self.rgb, self.a + under * (1 - self.a)
        small = lambda v: v.reshape(SIZE, S, SIZE, S, -1).mean((1, 3))
        rgb, a = small(rgb), small(a)
        rgb = np.where(a > 1e-3, rgb / np.maximum(a, 1e-3), 0)
        rgb = np.clip(rgb, 0, 1)
        return Image.fromarray((np.concatenate([rgb, a], 2) * 255 + 0.5).astype(np.uint8), "RGBA")
