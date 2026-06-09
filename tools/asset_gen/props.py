"""World props: trees, rocks, buildings, furniture, chests, braziers, portals.
Rendered as standalone sprites (Y-sorted at runtime). Origin = bottom-center."""
import math

from palette import (ARCANE, BONE, DARKLAND, FIRE, FOLIAGE, GOLD, GRASS, HOLY,
                     IRON, LEATHER, MOUNTAIN, OUTLINE, SAND, SHADOW, SNOW,
                     STONE, SWAMP, WATER, WOOD, darker, hx, lighter, mix, with_a)
from pixel import Canvas, rng_for


# ------------------------------------------------------------------ trees --
def tree_round(w, h, trunk, leaf_ramp, rng, snowy=False):
    c = Canvas(w, h)
    cx = w // 2
    c.rect(cx - 2, h - 9, 4, 9, trunk)
    c.rect(cx - 1, h - 9, 1, 9, lighter(trunk, 0.2))
    c.line(cx - 2, h - 4, cx - 5, h - 2, trunk)
    r = w // 2 - 2
    c.disc(cx, h - 12 - r // 2, r, leaf_ramp[1])
    c.disc(cx - r // 3, h - 14 - r // 2, r // 1.6, leaf_ramp[2])
    c.disc(cx + r // 4, h - 11 - r // 2, r // 1.8, leaf_ramp[2])
    for _ in range(10):
        a, d = rng.uniform(0, 6.28), rng.uniform(0, r * 0.85)
        c.dot(cx + math.cos(a) * d, h - 12 - r // 2 + math.sin(a) * d * 0.8, leaf_ramp[3])
    if snowy:
        for _ in range(8):
            a, d = rng.uniform(-2.6, -0.5), rng.uniform(0, r * 0.9)
            c.dot(cx + math.cos(a) * d, h - 12 - r // 2 + math.sin(a) * d * 0.8, SNOW[4])
    c.bevel(0.12, 0.18); c.outline()
    return c


def tree_pine(w, h, trunk, leaf_ramp, rng, snowy=False):
    c = Canvas(w, h)
    cx = w // 2
    c.rect(cx - 1, h - 7, 3, 7, trunk)
    layers = 4
    for i in range(layers):
        ly = h - 9 - i * (h - 14) // layers
        lw = (w - 4) * (layers - i) // layers
        for row in range(4):
            rw = lw - row * 2
            if rw > 0:
                c.rect(cx - rw // 2, ly - row, rw, 1, leaf_ramp[1 + (row > 1)])
        if snowy:
            c.rect(cx - lw // 2 + 1, ly - 3, max(1, lw - 2), 1, SNOW[3])
    c.dot(cx, h - 9 - (h - 14), leaf_ramp[3])
    c.bevel(0.1, 0.16); c.outline()
    return c


def tree_palm(rng):
    c = Canvas(26, 34)
    cx = 13
    for i in range(12):
        c.dot(cx - 1 + int(math.sin(i * 0.4) * 2), 33 - i * 2, WOOD[3])
        c.dot(cx + int(math.sin(i * 0.4) * 2), 33 - i * 2, WOOD[2])
    top_x, top_y = cx + 3, 10
    for ang in (-150, -110, -60, -20, 20, 60):
        a = math.radians(ang)
        for t in range(7):
            tt = t / 6
            x = top_x + math.cos(a) * t * 1.4
            y = top_y + math.sin(a) * t * 1.2 + tt * tt * 4
            c.dot(x, y, FOLIAGE[3] if t < 4 else FOLIAGE[2])
    c.disc(top_x, top_y, 1.6, WOOD[4])
    c.bevel(0.1, 0.14); c.outline()
    return c


def tree_swamp(rng):
    c = Canvas(30, 34)
    cx = 15
    c.rect(cx - 2, 24, 5, 10, mix(WOOD[2], SWAMP[2], 0.4))
    c.line(cx - 2, 26, cx - 6, 33, mix(WOOD[1], SWAMP[1], 0.4))
    c.disc(cx, 14, 9, SWAMP[2])
    c.disc(cx - 3, 11, 6, SWAMP[3])
    for dx in (-7, -3, 1, 5, 8):  # hanging moss strands
        ln = rng.randrange(4, 9)
        c.line(cx + dx, 18, cx + dx, 18 + ln, SWAMP[3])
        c.dot(cx + dx, 18 + ln, SWAMP[4])
    c.bevel(0.1, 0.18); c.outline()
    return c


def tree_dead(rng):
    c = Canvas(24, 32)
    cx = 12
    c.rect(cx - 1, 14, 3, 18, DARKLAND[3])
    c.line(cx, 16, cx - 6, 8, DARKLAND[3])
    c.line(cx + 1, 14, cx + 6, 5, DARKLAND[3])
    c.line(cx - 6, 8, cx - 8, 4, DARKLAND[2])
    c.line(cx + 6, 5, cx + 9, 3, DARKLAND[2])
    c.line(cx, 20, cx + 5, 18, DARKLAND[2])
    c.bevel(0.1, 0.2); c.outline()
    return c


def cactus(rng):
    c = Canvas(18, 28)
    cx = 9
    c.rect(cx - 2, 6, 4, 22, FOLIAGE[2])
    c.rect(cx - 1, 6, 1, 22, FOLIAGE[3])
    c.rect(cx - 6, 12, 4, 3, FOLIAGE[2]); c.rect(cx - 6, 8, 3, 6, FOLIAGE[2])
    c.rect(cx + 3, 16, 4, 3, FOLIAGE[2]); c.rect(cx + 4, 11, 3, 7, FOLIAGE[2])
    for _ in range(8):
        c.dot(rng.randrange(cx - 6, cx + 7), rng.randrange(7, 26), FOLIAGE[4])
    c.dot(cx, 5, hx('e87fb0'))
    c.bevel(0.14, 0.16); c.outline()
    return c


def pillar(broken):
    h = 16 if broken else 30
    c = Canvas(14, h)
    c.rect(3, 2, 8, h - 4, STONE[3])
    c.rect(4, 2, 2, h - 4, STONE[4])
    c.rect(2, h - 3, 10, 3, STONE[2])
    if broken:
        for x in range(3, 11):
            c.clear(x, 2 if x % 3 else 3)
        c.rect(3, 2, 8, 1, STONE[2])
    else:
        c.rect(2, 0, 10, 3, STONE[2])
    for y in range(5, h - 4, 4):
        c.dot(6, y, mix(STONE[2], FOLIAGE[3], 0.5))
    c.bevel(); c.outline()
    return c


def rock(size, ramp):
    w, h = {0: (12, 10), 1: (18, 14), 2: (26, 18)}[size]
    rng = rng_for('rock%d' % size)
    c = Canvas(w, h)
    c.ellipse(w / 2, h - h / 3, w / 2 - 1.4, h / 3, ramp[1])
    c.ellipse(w / 2 - 1, h - h / 3 - 1.5, w / 2 - 3, h / 4, ramp[2])
    c.dot(w / 3, h / 2 - 1, ramp[3])
    c.dot(w / 3 + 1, h / 2 - 1, ramp[3])
    c.line(w / 2, h - 3, w / 2 + 3, h - 5, ramp[0])
    c.bevel(); c.outline()
    return c


def bush(berry):
    rng = rng_for('bush%d' % berry)
    c = Canvas(16, 13)
    c.ellipse(8, 8, 6.4, 4, FOLIAGE[1])
    c.ellipse(7, 7, 4.4, 3, FOLIAGE[2])
    for _ in range(6):
        c.dot(rng.randrange(3, 13), rng.randrange(4, 10), FOLIAGE[3])
    if berry:
        for x, y in ((5, 7), (9, 5), (11, 8)):
            c.dot(x, y, hx('c03434')); c.dot(x, y - 1, hx('e85d4a'))
    c.bevel(0.12, 0.16); c.outline()
    return c


# -------------------------------------------------------------- buildings --
def building(w, h, roof_col, wall_col, sign=None, chimney=False, wide_door=False):
    c = Canvas(w, h)
    roof_h = h * 2 // 5
    wall_top = roof_h
    # walls: plaster + timber frame
    c.rect(2, wall_top, w - 4, h - wall_top - 1, wall_col)
    c.rect(2, wall_top, w - 4, 1, darker(wall_col, 0.75))
    for x in (2, w - 3):
        c.rect(x, wall_top, 1, h - wall_top - 1, WOOD[1])
    c.rect(2, h - 2, w - 4, 1, WOOD[1])
    for x in range(8, w - 6, 12):
        c.rect(x, wall_top + 1, 1, h - wall_top - 3, WOOD[2])
    # roof: shingle rows w/ overhang
    for i in range(roof_h):
        rw = w - 2 - (roof_h - i) * (w // 2 - 4) // roof_h
        col = roof_col if i % 3 else darker(roof_col, 0.78)
        c.rect((w - rw) // 2, i + 2, rw, 1, col)
    c.rect(2, roof_h + 1, w - 4, 1, darker(roof_col, 0.6))
    c.rect((w // 2) - 1, 0, 2, 3, darker(roof_col, 0.7))  # ridge cap
    if chimney:
        c.rect(w - 12, 2, 5, roof_h - 1, STONE[2])
        c.rect(w - 12, 2, 5, 1, STONE[3])
    # door (arched) + windows
    dw = 10 if wide_door else 8
    dx = (w - dw) // 2
    c.rect(dx, h - 13, dw, 12, WOOD[2])
    c.rect(dx + 1, h - 14, dw - 2, 1, WOOD[2])
    c.rect(dx + 1, h - 12, 1, 10, WOOD[3])
    c.dot(dx + dw - 3, h - 7, GOLD[3])
    for wx in (6, w - 12):
        c.rect(wx, h - 16, 6, 7, hx('3a3052'))
        c.rect(wx + 1, h - 15, 4, 5, hx('ffd166'))
        c.rect(wx + 2, h - 15, 1, 5, hx('ffe88a'))
        c.hollow_rect(wx, h - 16, 6, 7, WOOD[1])
    # hanging sign
    if sign:
        sx = w - 10
        c.line(sx + 3, wall_top + 2, sx + 3, wall_top + 5, IRON[2])
        c.rect(sx - 1, wall_top + 5, 9, 8, WOOD[3])
        c.hollow_rect(sx - 1, wall_top + 5, 9, 8, WOOD[1])
        icon = {'anvil': IRON[3], 'potion': hx('7fb32a'), 'paw': hx('cc7d9a'),
                'bed': hx('e8cf96'), 'coin': GOLD[3]}[sign]
        if sign == 'anvil':
            c.rect(sx + 1, wall_top + 8, 5, 2, icon); c.rect(sx + 2, wall_top + 10, 3, 1, IRON[2])
        elif sign == 'potion':
            c.rect(sx + 2, wall_top + 8, 3, 3, icon); c.dot(sx + 3, wall_top + 7, STONE[4])
        elif sign == 'paw':
            c.disc(sx + 3, wall_top + 9, 1.4, icon); c.dot(sx + 1, wall_top + 7, icon); c.dot(sx + 5, wall_top + 7, icon)
        elif sign == 'bed':
            c.rect(sx + 1, wall_top + 9, 5, 2, icon); c.dot(sx + 1, wall_top + 8, hx('c03434'))
        else:
            c.disc(sx + 3, wall_top + 9, 1.6, icon)
    c.bevel(0.1, 0.14); c.outline()
    return c


def stall(rng):
    c = Canvas(40, 34)
    # counter
    c.rect(3, 22, 34, 10, WOOD[3])
    c.rect(3, 22, 34, 2, WOOD[4])
    c.rect(3, 30, 34, 2, WOOD[1])
    # poles + striped awning
    c.rect(3, 8, 2, 16, WOOD[2]); c.rect(35, 8, 2, 16, WOOD[2])
    for i in range(38):
        col = hx('c03434') if (i // 5) % 2 else hx('f2efe4')
        c.rect(1 + i, 4 + (i % 3 == 2), 1, 5, col)
    c.rect(1, 9, 38, 1, darker(hx('c03434'), 0.7))
    # wares
    c.disc(10, 21, 2, hx('7fb32a')); c.disc(16, 21, 2, GOLD[3]); c.rect(24, 18, 4, 4, hx('5a9ae0'))
    c.bevel(0.1, 0.16); c.outline()
    return c


def well(rng):
    c = Canvas(24, 28)
    c.ellipse(12, 22, 9, 4.6, STONE[2])
    c.ellipse(12, 21, 7, 3.4, hx('1a4e5e'))
    c.ellipse(12, 24, 9, 2.6, STONE[3])
    c.rect(4, 8, 2, 14, WOOD[2]); c.rect(18, 8, 2, 14, WOOD[2])
    for i in range(9):
        c.rect(3 + i * 2, 6 - (i if i < 5 else 8 - i), 2, 2, WOOD[3])
    c.line(12, 10, 12, 16, LEATHER[2])
    c.rect(10, 16, 4, 4, WOOD[4])
    c.bevel(); c.outline()
    return c


# ------------------------------------------------------------- small props --
def crate():
    c = Canvas(14, 14)
    c.rect(1, 1, 12, 12, WOOD[3])
    c.hollow_rect(1, 1, 12, 12, WOOD[1])
    c.line(1, 1, 12, 12, WOOD[2]); c.line(12, 1, 1, 12, WOOD[2])
    c.bevel(); c.outline()
    return c


def barrel():
    c = Canvas(12, 16)
    c.ellipse(6, 8, 5, 7, WOOD[3])
    c.rect(1, 4, 10, 1, IRON[2]); c.rect(1, 11, 10, 1, IRON[2])
    c.rect(5, 2, 1, 12, WOOD[4])
    c.bevel(); c.outline()
    return c


def fence_h():
    c = Canvas(16, 12)
    c.rect(0, 4, 16, 2, WOOD[3]); c.rect(0, 8, 16, 2, WOOD[2])
    for x in (2, 12):
        c.rect(x, 2, 2, 10, WOOD[2]); c.dot(x, 2, WOOD[4])
    c.bevel(); c.outline()
    return c


def lamp(lit):
    c = Canvas(12, 26)
    c.rect(5, 6, 2, 19, IRON[1])
    c.rect(3, 24, 6, 2, IRON[2])
    c.hollow_rect(3, 1, 6, 6, IRON[2])
    if lit:
        c.rect(4, 2, 4, 4, hx('ffd166'))
        c.dot(5, 3, hx('fff3a6'))
    else:
        c.rect(4, 2, 4, 4, hx('3a3052'))
    c.bevel(); c.outline()
    return c


def signpost():
    c = Canvas(16, 20)
    c.rect(7, 4, 2, 16, WOOD[2])
    c.rect(2, 4, 12, 5, WOOD[4])
    c.hollow_rect(2, 4, 12, 5, WOOD[1])
    c.line(4, 6, 11, 6, WOOD[1])
    c.bevel(); c.outline()
    return c


def gravestone(v):
    c = Canvas(12, 16)
    if v == 0:
        c.rect(2, 4, 8, 11, STONE[2])
        c.ellipse(6, 5, 4, 3, STONE[2])
        c.line(4, 8, 8, 8, STONE[1]); c.line(6, 6, 6, 10, STONE[1])
    else:
        c.rect(3, 2, 6, 13, STONE[3])
        c.rect(1, 6, 10, 3, STONE[3])
        c.dot(4, 4, STONE[1])
    c.rect(1, 14, 10, 2, STONE[1])
    c.bevel(); c.outline()
    return c


def brazier_frames():
    out = []
    for f in range(4):
        c = Canvas(16, 24)
        c.rect(5, 14, 6, 7, IRON[1])
        c.rect(3, 20, 10, 2, IRON[2])
        c.ellipse(8, 13, 6, 2.4, IRON[2])
        # flames
        hgt = [6, 8, 7, 9][f]
        for i in range(hgt):
            wdt = max(1, 5 - i)
            col = FIRE[2 + min(3, i // 2)]
            c.rect(8 - wdt // 2 - (f % 2 if i > 2 else 0), 12 - i, wdt, 1, col)
        c.dot(8 + (f % 2) * 2 - 1, 4 - (f // 2), FIRE[4])
        c.bevel(); c.outline()
        out.append(c)
    return out


def campfire_frames():
    out = []
    for f in range(4):
        c = Canvas(18, 18)
        c.line(3, 15, 14, 13, WOOD[2]); c.line(3, 13, 14, 15, WOOD[3])
        hgt = [5, 7, 6, 8][f]
        for i in range(hgt):
            wdt = max(1, 6 - i)
            c.rect(9 - wdt // 2 + (f % 2 if i > 3 else 0), 12 - i, wdt, 1, FIRE[2 + min(3, i // 2)])
        c.dot(8 + (f * 7) % 5 - 2, 3, FIRE[4])
        c.bevel(); c.outline()
        out.append(c)
    return out


def chest(kind, open_):
    c = Canvas(18, 16)
    body = WOOD[3] if kind == 'wood' else (STONE[3] if kind == 'iron' else hx('5c359c'))
    trim = GOLD[3] if kind != 'iron' else IRON[3]
    c.rect(2, 6, 14, 9, body)
    c.rect(2, 6, 14, 1, lighter(body, 0.2))
    if open_:
        c.rect(2, 1, 14, 4, darker(body, 0.7))
        c.rect(3, 4, 12, 2, hx('14101e'))
        c.dot(6, 4, GOLD[4]); c.dot(10, 4, GOLD[4]); c.dot(8, 5, GOLD[3])
    else:
        c.rect(2, 3, 14, 4, body)
        c.rect(2, 3, 14, 1, lighter(body, 0.25))
        c.rect(8, 6, 2, 3, trim)
        c.dot(8, 8, OUTLINE)
    c.hollow_rect(2, 3 if not open_ else 6, 14, 12 if not open_ else 9, darker(body, 0.55))
    c.rect(4, 6, 1, 9, trim); c.rect(13, 6, 1, 9, trim)
    c.bevel(); c.outline()
    return c


def gold_pile(big):
    rng = rng_for('gold%d' % big)
    c = Canvas(16, 12)
    n = 14 if big else 7
    for _ in range(n):
        x, y = rng.randrange(2, 14), rng.randrange(5 if big else 7, 11)
        c.dot(x, y, GOLD[3]); c.dot(x, y - 1, GOLD[4])
    c.outline()
    return c


def pot():
    c = Canvas(12, 14)
    c.ellipse(6, 8, 5, 5, hx('a4724c'))
    c.ellipse(6, 4, 3, 1.6, hx('80543a'))
    c.rect(5, 6, 1, 5, hx('c49464'))
    c.bevel(); c.outline()
    return c


def bones_pile():
    c = Canvas(16, 10)
    c.line(2, 7, 7, 5, BONE[3]); c.dot(2, 6, BONE[4]); c.dot(7, 4, BONE[4])
    c.disc(11, 6, 2.4, BONE[3]); c.dot(10, 5, OUTLINE); c.dot(12, 5, OUTLINE)
    c.line(5, 8, 12, 9, BONE[2])
    c.bevel(); c.outline()
    return c


def crystal():
    c = Canvas(14, 20)
    for i, (x, h) in enumerate(((4, 9), (7, 14), (10, 7))):
        col = ARCANE[2 + i % 2]
        for y in range(h):
            wdt = max(1, 3 - abs(y - 2) // 3)
            c.rect(x - wdt // 2, 18 - y, wdt, 1, col)
        c.dot(x, 18 - h, ARCANE[5])
    c.rect(2, 17, 10, 3, STONE[1])
    c.bevel(0.2, 0.1); c.outline()
    return c


def gate(open_):
    c = Canvas(26, 30)
    c.rect(1, 2, 4, 28, STONE[2]); c.rect(21, 2, 4, 28, STONE[2])
    c.rect(1, 0, 24, 4, STONE[3])
    if not open_:
        for x in range(7, 21, 3):
            c.rect(x, 5, 1, 24, IRON[2])
            c.dot(x, 27, IRON[3])
        for y in (9, 16, 23):
            c.rect(5, y, 16, 1, IRON[1])
    c.bevel(); c.outline()
    return c


def altar():
    c = Canvas(24, 20)
    c.rect(4, 8, 16, 10, STONE[2])
    c.rect(2, 6, 20, 4, STONE[3])
    c.rect(2, 6, 20, 1, STONE[4])
    c.disc(12, 4, 2, ARCANE[4]); c.dot(12, 4, ARCANE[5])
    c.bevel(); c.outline()
    return c


def banner():
    c = Canvas(12, 26)
    c.rect(1, 0, 10, 2, WOOD[2])
    c.rect(2, 2, 8, 18, DARKLAND[2])
    c.rect(2, 2, 8, 1, DARKLAND[3])
    for i in range(4):
        c.dot(3 + i * 2, 20 + (i % 2), DARKLAND[2])
    c.disc(6, 8, 2.2, ARCANE[3]); c.dot(6, 8, ARCANE[5])
    c.bevel(); c.outline()
    return c


def portal_frames():
    out = []
    for f in range(4):
        c = Canvas(36, 44)
        # stone arch
        c.rect(2, 8, 6, 34, STONE[2]); c.rect(28, 8, 6, 34, STONE[2])
        c.rect(3, 9, 2, 32, STONE[3]); c.rect(29, 9, 2, 32, STONE[3])
        for i in range(5):
            c.rect(6 + i * 5, 2 + (0 if 1 <= i <= 3 else 2), 5, 5, STONE[2 + i % 2])
        c.rect(4, 40, 28, 3, STONE[1])
        # swirling energy
        for i in range(40):
            a = i * 0.7 + f * 1.57
            r = 2 + (i % 11)
            x = 18 + math.cos(a) * r * 0.75
            y = 24 + math.sin(a) * r * 1.15
            if 8 < x < 28 and 8 < y < 40:
                c.dot(x, y, ARCANE[2 + (i + f) % 4])
        c.disc(18, 24, 2.4, ARCANE[4 + (f % 2)])
        c.bevel(0.08, 0.1); c.outline()
        out.append(c)
    return out


def tent():
    c = Canvas(32, 26)
    for i in range(18):
        w = 2 + i * 1.5
        c.rect(16 - w / 2, 6 + i, w, 1, LEATHER[2] if i % 4 else LEATHER[1])
    c.line(16, 5, 16, 24, WOOD[2])
    c.rect(12, 16, 8, 9, darker(LEATHER[1], 0.55))
    c.bevel(0.12, 0.14); c.outline()
    return c


def shrine_sigil(kind):
    cols = {'dawn': GOLD, 'stone': MOUNTAIN, 'stars': ARCANE}[kind]
    c = Canvas(20, 26)
    c.rect(6, 14, 8, 10, STONE[2])
    c.rect(4, 22, 12, 3, STONE[1])
    c.disc(10, 9, 4.4, cols[2])
    c.disc(10, 9, 2.6, cols[3])
    c.dot(10, 9, cols[4] if len(cols) > 4 else lighter(cols[3], 0.5))
    c.bevel(); c.outline()
    return c


# ----------------------------------------------------------------- export --
def gen(sheet):
    rng = rng_for('props')
    sheet.add_image('prop/tree_oak', tree_round(28, 38, WOOD[2], FOLIAGE, rng_for('oak')))
    sheet.add_image('prop/tree_oak2', tree_round(24, 33, WOOD[2], FOLIAGE, rng_for('oak2')))
    sheet.add_image('prop/tree_pine', tree_pine(22, 36, WOOD[1], FOLIAGE, rng_for('pine')))
    sheet.add_image('prop/tree_snowpine', tree_pine(22, 36, WOOD[1],
                    [mix(f, hx('cdd9ea'), 0.25) for f in FOLIAGE], rng_for('spine'), snowy=True))
    sheet.add_image('prop/tree_palm', tree_palm(rng))
    sheet.add_image('prop/tree_swamp', tree_swamp(rng_for('willow')))
    sheet.add_image('prop/tree_dead', tree_dead(rng_for('dead')))
    sheet.add_image('prop/cactus', cactus(rng_for('cactus')))
    sheet.add_image('prop/pillar', pillar(False))
    sheet.add_image('prop/pillar_broken', pillar(True))
    for i in range(3):
        sheet.add_image('prop/rock_%d' % i, rock(i, MOUNTAIN))
    sheet.add_image('prop/bush', bush(0))
    sheet.add_image('prop/bush_berry', bush(1))

    sheet.add_image('prop/house_a', building(64, 60, hx('8c4a3a'), hx('d9c49a'), chimney=True))
    sheet.add_image('prop/house_b', building(56, 54, hx('4a6cb0'), hx('cfc0a0')))
    sheet.add_image('prop/smithy', building(64, 58, hx('555266'), hx('b8a888'), sign='anvil', chimney=True))
    sheet.add_image('prop/inn', building(80, 68, hx('7a5538'), hx('e0d0a8'), sign='bed', chimney=True, wide_door=True))
    sheet.add_image('prop/alchemist', building(56, 56, hx('3f6e2a'), hx('cfc0a0'), sign='potion'))
    sheet.add_image('prop/pethouse', building(52, 50, hx('a85a78'), hx('e0d0a8'), sign='paw'))
    sheet.add_image('prop/stall', stall(rng))
    sheet.add_image('prop/well', well(rng))
    sheet.add_image('prop/tent', tent())

    sheet.add_image('prop/crate', crate())
    sheet.add_image('prop/barrel', barrel())
    sheet.add_image('prop/fence', fence_h())
    sheet.add_image('prop/lamp_lit', lamp(True))
    sheet.add_image('prop/lamp_off', lamp(False))
    sheet.add_image('prop/signpost', signpost())
    sheet.add_image('prop/grave_0', gravestone(0))
    sheet.add_image('prop/grave_1', gravestone(1))
    sheet.add_image('prop/pot', pot())
    sheet.add_image('prop/bones_pile', bones_pile())
    sheet.add_image('prop/crystal', crystal())
    sheet.add_image('prop/altar', altar())
    sheet.add_image('prop/banner', banner())
    sheet.add_image('prop/gold_s', gold_pile(False))
    sheet.add_image('prop/gold_l', gold_pile(True))

    sheet.add_anim('prop/brazier', brazier_frames(), fps=8, loop=True)
    sheet.add_anim('prop/campfire', campfire_frames(), fps=8, loop=True)
    sheet.add_anim('prop/portal', portal_frames(), fps=7, loop=True)

    for k in ('wood', 'iron', 'epic'):
        sheet.add_image('prop/chest_%s' % k, chest(k, False))
        sheet.add_image('prop/chest_%s_open' % k, chest(k, True))
    sheet.add_image('prop/gate_closed', gate(False))
    sheet.add_image('prop/gate_open', gate(True))
    for k in ('dawn', 'stone', 'stars'):
        sheet.add_image('prop/sigil_%s' % k, shrine_sigil(k))
