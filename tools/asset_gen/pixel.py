"""Tiny pixel-art canvas DSL + sprite-sheet packer.

Canvas: RGBA numpy buffer with plot/line/disc/ellipse/rect primitives, an
auto-bevel shader (top-light / bottom-shade), a 1px outline pass, and dithering.
Sheet: shelf packer that records every placement into the shared manifest.
"""
import json
import math
import os
import random

import numpy as np
from PIL import Image

from palette import OUTLINE, mix, with_a


class Canvas:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = np.zeros((h, w, 4), dtype=np.uint8)

    # ---- primitives ------------------------------------------------------
    def dot(self, x, y, c):
        x, y = int(round(x)), int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            if c[3] >= 255 or self.px[y, x, 3] == 0:
                self.px[y, x] = c
            else:  # alpha blend
                a = c[3] / 255.0
                dst = self.px[y, x].astype(float)
                self.px[y, x, :3] = (np.array(c[:3]) * a + dst[:3] * (1 - a)).astype(np.uint8)
                self.px[y, x, 3] = min(255, int(c[3] + dst[3] * (1 - a)))

    def rect(self, x, y, w, h, c):
        for yy in range(int(y), int(y + h)):
            for xx in range(int(x), int(x + w)):
                self.dot(xx, yy, c)

    def clear(self, x, y):
        x, y = int(x), int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y, x] = (0, 0, 0, 0)

    def round_rect(self, x, y, w, h, c):
        self.rect(x, y, w, h, c)
        for cx, cy in ((x, y), (x + w - 1, y), (x, y + h - 1), (x + w - 1, y + h - 1)):
            self.clear(cx, cy)

    def hollow_rect(self, x, y, w, h, c):
        for xx in range(int(x), int(x + w)):
            self.dot(xx, y, c); self.dot(xx, y + h - 1, c)
        for yy in range(int(y), int(y + h)):
            self.dot(x, yy, c); self.dot(x + w - 1, yy, c)

    def line(self, x0, y0, x1, y1, c, w=1):
        x0, y0, x1, y1 = int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))
        dx, dy = abs(x1 - x0), abs(y1 - y0)
        sx, sy = (1 if x0 < x1 else -1), (1 if y0 < y1 else -1)
        err = dx - dy
        while True:
            if w == 1:
                self.dot(x0, y0, c)
            else:
                self.disc(x0, y0, w / 2.0, c)
            if x0 == x1 and y0 == y1:
                break
            e2 = 2 * err
            if e2 > -dy:
                err -= dy; x0 += sx
            if e2 < dx:
                err += dx; y0 += sy

    def disc(self, cx, cy, r, c):
        for yy in range(int(cy - r - 1), int(cy + r + 2)):
            for xx in range(int(cx - r - 1), int(cx + r + 2)):
                if (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r + 0.4:
                    self.dot(xx, yy, c)

    def ellipse(self, cx, cy, rx, ry, c):
        if rx <= 0 or ry <= 0:
            return
        for yy in range(int(cy - ry - 1), int(cy + ry + 2)):
            for xx in range(int(cx - rx - 1), int(cx + rx + 2)):
                if ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.12:
                    self.dot(xx, yy, c)

    def ring(self, cx, cy, r, c, thick=1.0):
        for yy in range(int(cy - r - 2), int(cy + r + 3)):
            for xx in range(int(cx - r - 2), int(cx + r + 3)):
                d = math.hypot(xx - cx, yy - cy)
                if abs(d - r) <= thick * 0.5 + 0.18:
                    self.dot(xx, yy, c)

    def vgrad(self, x, y, w, h, top, bottom):
        for yy in range(h):
            t = yy / max(1, h - 1)
            cc = mix(top, bottom, t)
            for xx in range(w):
                self.dot(x + xx, y + yy, cc)

    def sprinkle(self, rng, x, y, w, h, c, n):
        for _ in range(n):
            self.dot(x + rng.randrange(w), y + rng.randrange(h), c)

    # ---- passes ------------------------------------------------------------
    def mask(self):
        return self.px[:, :, 3] > 60

    def outline(self, color=OUTLINE, inside=False):
        """1px outline around opaque pixels (outside by default)."""
        m = self.mask()
        grown = np.zeros_like(m)
        grown[1:, :] |= m[:-1, :]; grown[:-1, :] |= m[1:, :]
        grown[:, 1:] |= m[:, :-1]; grown[:, :-1] |= m[:, 1:]
        edge = grown & ~m
        self.px[edge] = color
        return self

    def bevel(self, light_amt=0.30, dark_amt=0.26, alpha_floor=200):
        """Auto top-light/bottom-shade: cheap cohesive pixel shading."""
        m = self.px[:, :, 3] >= alpha_floor
        up = np.zeros_like(m); up[1:, :] = m[:-1, :]
        dn = np.zeros_like(m); dn[:-1, :] = m[1:, :]
        lit = m & ~up
        shd = m & ~dn & ~lit
        f = self.px[:, :, :3].astype(np.int16)
        f[lit] = np.clip(f[lit] + (255 - f[lit]) * light_amt, 0, 255)
        f[shd] = np.clip(f[shd] * (1 - dark_amt), 0, 255)
        self.px[:, :, :3] = f.astype(np.uint8)
        return self

    def tint(self, c, t):
        m = self.mask()
        f = self.px[:, :, :3].astype(float)
        tgt = np.array(c[:3], dtype=float)
        f[m] = f[m] + (tgt - f[m]) * t
        self.px[:, :, :3] = f.astype(np.uint8)
        return self

    def mul_alpha(self, f):
        self.px[:, :, 3] = (self.px[:, :, 3].astype(float) * f).astype(np.uint8)
        return self

    def hflip(self):
        out = Canvas(self.w, self.h)
        out.px = self.px[:, ::-1].copy()
        return out

    def paste(self, other, x, y):
        for yy in range(other.h):
            for xx in range(other.w):
                p = other.px[yy, xx]
                if p[3] > 0:
                    self.dot(x + xx, y + yy, tuple(int(v) for v in p))
        return self

    def scaled(self, k):
        out = Canvas(self.w * k, self.h * k)
        out.px = np.repeat(np.repeat(self.px, k, axis=0), k, axis=1)
        return out

    def rotated90(self, times=1):
        out = Canvas(self.h if times % 2 else self.w, self.w if times % 2 else self.h)
        out.px = np.rot90(self.px, -times).copy()
        return out

    def image(self):
        return Image.fromarray(self.px, 'RGBA')


class Sheet:
    """Shelf packer. add() returns nothing you need; placements go to manifest."""

    def __init__(self, name, width=1024):
        self.name = name
        self.width = width
        self.cx = self.cy = self.row_h = 0
        self.strips = []   # (img, x, y)
        self.entries = {}  # manifest payloads

    def _place(self, w, h):
        if self.cx + w > self.width:
            self.cx = 0
            self.cy += self.row_h
            self.row_h = 0
        x, y = self.cx, self.cy
        self.cx += w
        self.row_h = max(self.row_h, h)
        return x, y

    def add_anim(self, key, frames, fps=8, loop=True):
        fw, fh = frames[0].w, frames[0].h
        x, y = self._place(fw * len(frames), fh)
        for i, f in enumerate(frames):
            self.strips.append((f.image(), x + i * fw, y))
        self.entries[key] = {'kind': 'anim', 'sheet': self.name, 'x': x, 'y': y,
                             'w': fw, 'h': fh, 'count': len(frames), 'fps': fps, 'loop': loop}

    def add_image(self, key, canvas, extra=None):
        x, y = self._place(canvas.w, canvas.h)
        self.strips.append((canvas.image(), x, y))
        e = {'kind': 'img', 'sheet': self.name, 'x': x, 'y': y, 'w': canvas.w, 'h': canvas.h}
        if extra:
            e.update(extra)
        self.entries[key] = e

    def save(self, out_dir, manifest):
        h = self.cy + self.row_h
        if h == 0:
            return
        img = Image.new('RGBA', (self.width, max(1, h)), (0, 0, 0, 0))
        for s, x, y in self.strips:
            img.alpha_composite(s, (x, y))
        path = os.path.join(out_dir, 'sheets', self.name + '.png')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        img.save(path)
        manifest['sheets'][self.name] = {'file': 'sheets/%s.png' % self.name,
                                         'w': img.width, 'h': img.height}
        manifest['sprites'].update(self.entries)


def new_manifest():
    return {'version': 2, 'sheets': {}, 'sprites': {}, 'tiles': {}, 'audio': {},
            'fonts': {}, 'ui': {}}


def save_manifest(manifest, out_dir):
    with open(os.path.join(out_dir, 'manifest.json'), 'w') as f:
        json.dump(manifest, f, separators=(',', ':'), sort_keys=True)


def rng_for(name):
    return random.Random(hash(name) & 0xFFFFFFFF)
