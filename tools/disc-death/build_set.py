"""Adds the pictures the death of TEK-R1 is drawn with to
bin/sprites/boss1-disc.mset (docs/mechanics/boss-1-death.md): the rim
turned so fast that its segments are gone, made of the set's own rim, and
the puffs, the glow, the line and the streak, made of numbers.

    python build_set.py ../../bin/sprites/boss1-disc.mset

Run again it replaces its own pictures and leaves the disc's alone. The
light is white and lives in the alpha: the game tints it. The puffs come
in pairs, the smoke and the fire of one shape. Needs numpy and Pillow.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image

PUFF_SIDE = 192
SHAPES = 4
SEED = 20261225


def ease(x):
    return x * x * (3 - 2 * x)


def noise(x, y, table):
    xi, yi = np.floor(x).astype(int), np.floor(y).astype(int)
    fx, fy = ease(x - xi), ease(y - yi)
    at = lambda i, j: table[(yi + j) % 256, (xi + i) % 256]
    top = at(0, 0) + (at(1, 0) - at(0, 0)) * fx
    low = at(0, 1) + (at(1, 1) - at(0, 1)) * fx
    return top + (low - top) * fy


def clouds(x, y, dice):
    """Five octaves of noise, about 0..1."""
    total, share = 0, 0.5
    for _ in range(5):
        total = total + share * noise(x, y, dice.random((256, 256)))
        x, y, share = x * 2.03, y * 2.03, share / 2
    return total


def puff(dice):
    """One shape twice: its smoke, lit from above, and its fire."""
    line = (np.arange(PUFF_SIDE) - PUFF_SIDE / 2) / (PUFF_SIDE / 2)
    u, v = np.meshgrid(line, line)
    warp_u = clouds(u * 2 + 9, v * 2 + 3, dice) - 0.5
    warp_v = clouds(u * 2 + 2, v * 2 + 8, dice) - 0.5
    ragged = np.hypot(u + warp_u * 0.7, v + warp_v * 0.7)
    curls = clouds(u * 3.2 + warp_u * 2 + 20, v * 3.2 + warp_v * 2 + 20, dice)
    edge = 1 - ease(np.clip((np.hypot(u, v) - 0.6) / 0.38, 0, 1))
    body = ease(np.clip((0.86 - ragged + (curls - 0.5) * 0.9) / 0.5, 0, 1)) * edge
    lit = np.clip(0.62 + (curls - 0.5) * 1.5 - (v * 0.22 + u * 0.1), 0, 1)
    hot = np.clip(body * (0.25 + 1.5 * np.clip(curls * 1.7 - 0.45, 0, 1)), 0, 1)
    return picture(lit, body * 235 / 255), picture(np.ones_like(hot), hot)


def picture(grey, alpha):
    channels = np.dstack([grey, grey, grey, alpha])
    return Image.fromarray((np.clip(channels, 0, 1) * 255 + 0.5).astype(np.uint8), 'RGBA')


def glow(side=128):
    line = (np.arange(side) + 0.5 - side / 2) / (side / 2)
    away = np.hypot(*np.meshgrid(line, line))
    return picture(np.ones((side, side)), np.clip(1 - away, 0, 1) ** 2.6)


def across(count):
    v = (np.arange(count) - (count - 1) / 2) / (count / 2)
    return np.clip(1 - v * v, 0, 1)


def line(width=4, height=32):
    alpha = np.repeat((across(height) ** 2.2)[:, None], width, axis=1)
    return picture(np.ones_like(alpha), alpha)


def streak(width=128, height=16):
    u = np.arange(width) / (width - 1)
    alpha = np.outer(across(height) ** 2, u * u * np.minimum(1, (1 - u) * 12))
    return picture(np.ones_like(alpha), alpha)


def blurred(rim, worn):
    """Every circle of the ring averaged, half new and half battered."""
    ring = Image.blend(rim, worn, 0.5)
    source = np.asarray(ring, dtype=np.float64) / 255
    premult = np.dstack([source[..., :3] * source[..., 3:], source[..., 3]])
    middle = (rim.width - 1) / 2
    y, x = np.indices(premult.shape[:2])
    away = np.hypot(x - middle, y - middle)
    # The circles half a pixel apart, each pixel shared between two
    place = away * 2
    low = np.floor(place).astype(int)
    share = place - low
    count = low.max() + 2
    weight = np.bincount(low.ravel(), (1 - share).ravel(), count) + \
        np.bincount((low + 1).ravel(), share.ravel(), count)
    out = np.empty_like(premult)
    for k in range(4):
        total = np.bincount(low.ravel(), ((1 - share) * premult[..., k]).ravel(), count) + \
            np.bincount((low + 1).ravel(), (share * premult[..., k]).ravel(), count)
        mean = total / np.maximum(weight, 1e-9)
        out[..., k] = mean[low] * (1 - share) + mean[low + 1] * share
    alpha = np.maximum(out[..., 3:], 1e-3)
    colour = np.dstack([np.clip(out[..., :3] / alpha, 0, 1), np.clip(out[..., 3], 0, 1)])
    return Image.fromarray((colour * 255 + 0.5).astype(np.uint8), 'RGBA')


def png_bytes(image):
    buffer = io.BytesIO()
    image.save(buffer, 'PNG')
    return buffer.getvalue()


def read_set(path):
    with open(path, 'rb') as source:
        data = source.read()
    size = struct.unpack('<I', data[6:10])[0]
    manifest = json.loads(data[10:10 + size].decode('utf-8'))
    images = data[10 + size:]
    blobs = {sprite['name']: images[sprite['offset']:sprite['offset'] + sprite['size']]
             for sprite in manifest['sprites']}
    return manifest, blobs


def write_set(path, manifest, blobs):
    offset = 0
    for sprite in manifest['sprites']:
        sprite['offset'] = offset
        sprite['size'] = len(blobs[sprite['name']])
        offset += sprite['size']
    packed = json.dumps(manifest, indent=2, ensure_ascii=False).encode('utf-8')
    with open(path, 'wb') as out:
        out.write(b'MSET' + struct.pack('<HI', 1, len(packed)) + packed)
        for sprite in manifest['sprites']:
            out.write(blobs[sprite['name']])
    return 10 + len(packed) + offset


def build(path):
    manifest, blobs = read_set(path)
    opened = lambda name: Image.open(io.BytesIO(blobs[name])).convert('RGBA')
    dice = np.random.default_rng(SEED)
    made = [('rimBlur', blurred(opened('rim'), opened('rimDamaged')),
             'the ring turned so fast its segments are gone; drawn in the death only')]
    for i in range(SHAPES):
        smoke, fire = puff(dice)
        made.append((f'smoke{i}', smoke, 'a puff of smoke, lit from above; the death only'))
        made.append((f'fire{i}', fire, f'the light in the puff smoke{i}, added; the death only'))
    made.append(('glow', glow(), 'a soft dot of light, added; the death only'))
    made.append(('line', line(), 'light along the middle row, added; the death only'))
    made.append(('streak', streak(), 'the same growing to its right end; the death only'))

    names = {name for name, _, _ in made}
    manifest['sprites'] = [s for s in manifest['sprites'] if s['name'] not in names]
    for name, image, what in made:
        manifest['sprites'].append({'name': name, 'description': f'{what}; '
                                    f'{image.width}x{image.height}', 'offset': 0, 'size': 0})
        blobs[name] = png_bytes(image)
    total = write_set(path, manifest, blobs)
    print(f'{len(manifest["sprites"])} sprites, {total} bytes -> {path}')


if __name__ == '__main__':
    if len(sys.argv) == 2:
        build(sys.argv[1])
    else:
        sys.exit(__doc__)
