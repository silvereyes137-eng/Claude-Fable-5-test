"""Title logo + main-menu background vista (640x400, scaled 2x at runtime)."""
import math
import os

from palette import (ARCANE, DARKLAND, FIRE, GOLD, OUTLINE, SHADOW, hx,
                     lighter, mix, with_a)
from pixel import Canvas, rng_for

# chunky 8x10 logotype letters
_LOGO = {
    'E': ["####", "#...", "###.", "#...", "####"],
    'M': ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
    'B': ["###.", "#..#", "###.", "#..#", "###."],
    'R': ["###.", "#..#", "###.", "#.#.", "#..#"],
    'V': ["#...#", "#...#", "#...#", ".#.#.", "..#.."],
    'I': ["###", ".#.", ".#.", ".#.", "###"],
    'L': ["#...", "#...", "#...", "#...", "####"],
}


def logo():
    word = 'EMBERVEIL'
    cell = 6  # pixel block size
    glyphs = [_LOGO[ch] for ch in word]
    w = sum(len(g[0]) + 1 for g in glyphs) * cell + cell * 2
    h = 5 * cell + cell * 4
    c = Canvas(w, h)
    x = cell
    for g in glyphs:
        gw = len(g[0])
        for ry, row in enumerate(g):
            for rx, ch in enumerate(row):
                if ch == '#':
                    px, py = x + rx * cell, cell * 2 + ry * cell
                    t = ry / 4
                    col = mix(GOLD[4], FIRE[3], t)
                    c.rect(px, py, cell, cell, col)
                    c.rect(px, py, cell, 2, mix(hx('fff3a6'), GOLD[4], t))
                    c.rect(px, py + cell - 1, cell, 1, mix(GOLD[2], FIRE[1], t))
        x += (gw + 1) * cell
    c.outline(OUTLINE)
    c.outline(with_a(hx('0d0a14'), 160))  # double outline for weight
    # ember sparks above
    rng = rng_for('logo')
    for _ in range(26):
        sx, sy = rng.randrange(cell, w - cell), rng.randrange(0, cell * 2)
        if rng.random() < 0.5:
            c.dot(sx, sy, FIRE[3 + rng.randrange(3)])
    return c


def menu_bg():
    W, H = 640, 400
    c = Canvas(W, H)
    rng = rng_for('vista')
    # dusk sky gradient
    c.vgrad(0, 0, W, 240, hx('241638'), hx('8a3a3a'))
    c.vgrad(0, 200, W, 40, hx('8a3a3a'), hx('c46a3a'))
    # stars
    for _ in range(90):
        x, y = rng.randrange(W), rng.randrange(0, 170)
        a = 255 - y
        c.dot(x, y, with_a(hx('ffffff'), max(40, a - rng.randrange(80))))
    # moon
    c.disc(520, 70, 26, hx('e8eff8'))
    c.disc(512, 64, 22, mix(hx('e8eff8'), hx('241638'), 0.12))
    c.disc(530, 76, 4, hx('cdd9ea')); c.disc(512, 80, 3, hx('cdd9ea'))
    # far mountains
    def ridge(base_y, amp, col, step=3, seedk='r1'):
        r2 = rng_for(seedk)
        y = base_y
        pts = []
        for x in range(0, W + step, step):
            y += r2.uniform(-amp, amp)
            y = max(base_y - 46, min(base_y + 26, y))
            pts.append((x, y))
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            for xx in range(int(x0), int(x1)):
                t = (xx - x0) / max(1, (x1 - x0))
                yy = y0 + (y1 - y0) * t
                for fy in range(int(yy), H):
                    c.dot(xx, fy, col)
    ridge(180, 7, hx('3c2260'), seedk='m1')
    ridge(225, 6, hx('2c1d47'), seedk='m2')
    # citadel silhouette on right ridge
    bx, by = 470, 190
    for i, (dx, w_, h_) in enumerate(((0, 16, 50), (20, 12, 70), (36, 16, 44))):
        c.rect(bx + dx, by - h_, w_, h_, hx('1c1233'))
        c.rect(bx + dx - 2, by - h_, w_ + 4, 4, hx('1c1233'))
        for t in range(0, w_, 5):
            c.rect(bx + dx + t, by - h_ - 4, 3, 4, hx('1c1233'))
    c.dot(bx + 26, by - 60, ARCANE[4])  # sorcerous light
    c.dot(bx + 26, by - 59, ARCANE[3])
    # near forest silhouette
    ridge(265, 9, hx('16101f'), seedk='f1')
    for _ in range(70):
        x = rng.randrange(W)
        y = 268 + rng.randrange(-12, 8)
        ht = rng.randrange(14, 30)
        for i in range(ht):
            w_ = max(1, (ht - i) // 3)
            c.rect(x - w_ // 2, y - i, w_, 1, hx('110c18'))
    # foreground ground
    c.vgrad(0, 290, W, 110, hx('110c18'), hx('0d0a14'))
    # drifting embers
    for _ in range(46):
        x, y = rng.randrange(W), rng.randrange(240, 390)
        c.dot(x, y, with_a([FIRE[2], FIRE[3], FIRE[4]][rng.randrange(3)], rng.randrange(110, 230)))
    # path glow to citadel
    for i in range(60):
        t = i / 59
        x = 320 + (bx + 26 - 320) * t + rng.uniform(-6, 6)
        y = 390 - t * 175
        c.dot(x, y, with_a(GOLD[3], int(90 * (1 - t))))
    return c


def gen(sheet, out_dir):
    sheet.add_image('title/logo', logo())
    # background saved standalone (big)
    bg = menu_bg()
    path = os.path.join(out_dir, 'sheets', 'menu_bg.png')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bg.image().save(path)
