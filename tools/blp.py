"""Writes a picture as the game's own BLP2 file: DXT5 with every smaller size in it, so the picture
stays smooth when it is drawn small. Needs Pillow and numpy."""
import struct

import numpy as np

HEADER = 20 + 16 * 4 + 16 * 4 + 1024  # (the palette's room is there, unused, as in the game's own)


def _blocks(rgba):
    h, w = rgba.shape[:2]
    H, W = max(4, h), max(4, w)
    full = np.pad(rgba, ((0, H - h), (0, W - w), (0, 0)), mode="edge")
    return full.reshape(H // 4, 4, W // 4, 4, 4).swapaxes(1, 2).reshape(-1, 16, 4).astype(np.float32)


def _565(colour):
    c = np.clip(np.round(colour / 255 * (31, 63, 31)), 0, (31, 63, 31)).astype(np.uint32)
    return c[:, 0] << 11 | c[:, 1] << 5 | c[:, 2]


def _rgb(packed):
    r, g, b = packed >> 11, packed >> 5 & 63, packed & 31
    return np.stack([r << 3 | r >> 2, g << 2 | g >> 4, b << 3 | b >> 2], 1).astype(np.float32)


def dxt5(rgba):
    block = _blocks(rgba)
    rgb, alpha = block[..., :3], block[..., 3]
    # Alpha: eight steps between the block's most and least.
    hi, lo = np.round(alpha.max(1)), np.round(alpha.min(1))
    span = np.maximum(hi - lo, 1)[:, None]
    step = np.round((hi[:, None] - alpha) / span * 7).astype(np.uint64)
    code = np.where(step == 0, 0, np.where(step == 7, 1, step + 1)).astype(np.uint64)
    code[hi == lo] = 0
    bits = np.zeros(len(block), np.uint64)
    for i in range(16):
        bits |= code[:, i] << np.uint64(3 * i)
    # Colour: four steps along the line the block's colours lie on (seen pixels count, clear ones don't).
    weight = np.maximum(alpha, 1)[..., None]
    mean = (rgb * weight).sum(1, keepdims=True) / weight.sum(1, keepdims=True)
    off = (rgb - mean) * np.sqrt(weight / 255)
    axis = np.linalg.eigh(np.einsum("nij,nik->njk", off, off))[1][:, :, 2]
    along = np.einsum("nij,nj->ni", rgb - mean, axis)
    along = np.where(alpha > 0, along, 0)
    a = _565(mean[:, 0] + axis * along.max(1, keepdims=True))
    b = _565(mean[:, 0] + axis * along.min(1, keepdims=True))
    c0, c1 = np.maximum(a, b), np.minimum(a, b)
    p0, p1 = _rgb(c0), _rgb(c1)
    steps = np.stack([p0, p1, (2 * p0 + p1) / 3, (p0 + 2 * p1) / 3], 1)
    pick = ((rgb[:, :, None] - steps[:, None]) ** 2).sum(3).argmin(2).astype(np.uint32)
    index = np.zeros(len(block), np.uint32)
    for i in range(16):
        index |= pick[:, i] << np.uint32(2 * i)
    out = np.zeros(len(block), np.dtype([("a", "u1", 2), ("ai", "u1", 6), ("c0", "<u2"), ("c1", "<u2"), ("ci", "<u4")]))
    out["a"] = np.stack([hi, lo], 1)
    out["ai"] = bits.astype("<u8").view(np.uint8).reshape(-1, 8)[:, :6]
    out["c0"], out["c1"], out["ci"] = c0, c1, index
    return out.tobytes()


def save_blp(image, path):
    width, height = image.size
    level = np.asarray(image.convert("RGBA"), np.float32)
    noise = np.random.default_rng(3)
    chunks = []
    while True:
        # (a hair of noise hides the steps of a slow dark fade)
        dither = np.zeros_like(level)
        dither[..., :3] = noise.uniform(-1.6, 1.6, level.shape[:2] + (1,))
        chunks.append(dxt5(np.clip(level + dither, 0, 255)))
        h, w = level.shape[:2]
        if h == 1 and w == 1:
            break
        a = level[..., 3:]
        solid = np.concatenate([level[..., :3] * a, a], 2).reshape(max(1, h // 2), min(2, h), max(1, w // 2), min(2, w), 4).mean((1, 3))
        level = np.concatenate([solid[..., :3] / np.maximum(solid[..., 3:], 1e-3), solid[..., 3:]], 2)
    places, at = [], HEADER
    for chunk in chunks:
        places.append(at)
        at += len(chunk)
    empty = [0] * (16 - len(chunks))
    with open(path, "wb") as f:
        f.write(b"BLP2" + struct.pack("<I4B2I", 1, 2, 8, 7, 1, width, height))
        f.write(struct.pack("<16I", *places, *empty) + struct.pack("<16I", *map(len, chunks), *empty))
        f.write(bytes(1024) + b"".join(chunks))
