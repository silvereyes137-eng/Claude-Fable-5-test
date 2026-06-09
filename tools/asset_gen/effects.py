"""Combat & spell VFX sprites. White/neutral effects are tinted at runtime
(modulate) so one slash serves all damage schools."""
import math

from palette import (ARCANE, FIRE, FROST, GOLD, HOLY, OUTLINE, POISON, SHADOW,
                     STONE, WHITE, hx, lighter, mix, with_a)
from pixel import Canvas


def _slash(size, f):
    """Crescent sweep, 4 frames rotating through the arc."""
    s = {0: 20, 1: 28, 2: 40}[size]
    c = Canvas(s, s)
    cx = cy = s / 2
    r = s / 2 - 2
    start = -2.2 + f * 0.9
    for i in range(26):
        t = i / 25
        a = start + t * 1.5
        rr = r * (0.75 + 0.25 * math.sin(t * math.pi))
        x, y = cx + math.cos(a) * rr, cy + math.sin(a) * rr
        alpha = int(240 * math.sin(t * math.pi))
        c.disc(x, y, 1.6 if size else 1.1, with_a(WHITE, alpha))
        if size == 2:
            c.disc(x, y, 0.8, with_a(hx('fff3d6'), alpha))
    return c


def _bolt(ramp, f, w=14, h=10, tail=True):
    c = Canvas(w, h)
    cx, cy = w - 4, h / 2
    r = 2.4 + 0.4 * (f % 2)
    if tail:
        for i in range(5):
            t = i / 4
            c.disc(cx - 3 - i * 2, cy + math.sin(f * 1.6 + i) * 1.2,
                   max(0.7, r - 0.5 - i * 0.4), with_a(ramp[2], int(200 * (1 - t))))
    c.disc(cx, cy, r, ramp[3])
    c.disc(cx, cy, r - 1.2, ramp[4])
    c.dot(cx, cy, ramp[-1])
    return c


def _explosion(ramp, n, size):
    out = []
    for f in range(n):
        c = Canvas(size, size)
        cx = cy = size / 2
        t = f / (n - 1)
        r = (size / 2 - 2) * (0.25 + 0.75 * t)
        if t < 0.75:
            c.disc(cx, cy, r, with_a(ramp[2], int(230 * (1 - t * 0.7))))
            c.disc(cx, cy, r * 0.7, with_a(ramp[3], 220))
            c.disc(cx, cy, r * 0.4, with_a(ramp[4], 240))
            c.disc(cx, cy, r * 0.2, with_a(ramp[-1], 255))
        else:
            c.ring(cx, cy, r, with_a(ramp[3], int(220 * (1 - t))), 2.4)
        for i in range(int(6 + 8 * t)):
            a = i * 2.4 + f
            d = r * (0.85 + 0.35 * ((i * 7) % 5) / 5)
            c.dot(cx + math.cos(a) * d, cy + math.sin(a) * d,
                  with_a(ramp[2 + i % 3], int(220 * (1 - t * 0.8))))
        out.append(c)
    return out


def _ring_burst(ramp, n, size, double=False):
    out = []
    for f in range(n):
        c = Canvas(size, size)
        cx = cy = size / 2
        t = (f + 1) / n
        r = (size / 2 - 2) * t
        c.ring(cx, cy, r, with_a(ramp[3], int(240 * (1 - t * 0.75))), 2.2)
        c.ring(cx, cy, max(1, r - 3), with_a(ramp[4], int(160 * (1 - t))), 1.2)
        if double and r > 6:
            c.ring(cx, cy, r - 6, with_a(ramp[2], int(150 * (1 - t))), 1.4)
        out.append(c)
    return out


def _cloud(ramp, n, size):
    out = []
    for f in range(n):
        c = Canvas(size, size)
        cx = cy = size / 2
        t = f / (n - 1)
        for i in range(7):
            a = i * 0.9 + f * 0.5
            d = (size / 4) * (0.5 + 0.5 * math.sin(i + f))
            rr = size / 5 * (1 - t * 0.4) * (0.7 + 0.3 * ((i * 3) % 4) / 4)
            c.disc(cx + math.cos(a) * d, cy + math.sin(a) * d * 0.7, rr,
                   with_a(ramp[1 + i % 3], int(170 * (1 - t * 0.85))))
        out.append(c)
    return out


def _sparkle_rise(ramp, n, w, h):
    out = []
    for f in range(n):
        c = Canvas(w, h)
        t = f / (n - 1)
        for i in range(6):
            sx = (i * 5 + f * 2) % (w - 2) + 1
            sy = h - 3 - ((i * 7 + f * 4) % (h - 4))
            a = int(230 * (1 - t * 0.6))
            c.dot(sx, sy, with_a(ramp[3], a))
            if (i + f) % 2:
                c.dot(sx, sy - 1, with_a(ramp[-1], a))
                c.dot(sx + 1, sy, with_a(ramp[2], a // 2))
        out.append(c)
    return out


def _star(c, cx, cy, r, col):
    c.line(cx - r, cy, cx + r, cy, col)
    c.line(cx, cy - r, cx, cy + r, col)
    c.dot(cx, cy, lighter(col, 0.6))


def gen(sheet):
    for i, nm in enumerate(('slash_s', 'slash_m', 'slash_l')):
        sheet.add_anim('fx/' + nm, [_slash(i, f) for f in range(4)], fps=20, loop=False)

    # impacts / hits
    out = []
    for f in range(4):
        c = Canvas(18, 18)
        t = f / 3
        for i in range(6):
            a = i * 1.05 + 0.3
            d = 2 + t * 6
            c.line(9 + math.cos(a) * d * 0.4, 9 + math.sin(a) * d * 0.4,
                   9 + math.cos(a) * d, 9 + math.sin(a) * d, with_a(WHITE, int(240 * (1 - t))))
        if f < 2:
            c.disc(9, 9, 2.5 - f, hx('fff3d6'))
        out.append(c)
    sheet.add_anim('fx/impact', out, fps=20, loop=False)

    # school bolts
    for nm, ramp in (('fire_bolt', FIRE), ('frost_bolt', FROST), ('arcane_bolt', ARCANE),
                     ('shadow_bolt', SHADOW), ('poison_bolt', POISON)):
        sheet.add_anim('fx/' + nm, [_bolt(ramp, f) for f in range(4)], fps=12, loop=True)
    # web glob
    out = []
    for f in range(4):
        c = Canvas(12, 12)
        c.disc(6, 6, 3 + 0.4 * (f % 2), with_a(hx('e8e4d8'), 220))
        for i in range(5):
            a = i * 1.25 + f * 0.4
            c.line(6, 6, 6 + math.cos(a) * 5, 6 + math.sin(a) * 5, with_a(hx('cfc6ad'), 160))
        out.append(c)
    sheet.add_anim('fx/web_ball', out, fps=10, loop=True)

    sheet.add_anim('fx/fire_explosion', _explosion(FIRE, 6, 36), fps=14, loop=False)
    sheet.add_anim('fx/big_explosion', _explosion(FIRE, 7, 52), fps=13, loop=False)
    sheet.add_anim('fx/shadow_burst', _explosion(SHADOW, 6, 36), fps=14, loop=False)
    sheet.add_anim('fx/frost_nova', _ring_burst(FROST, 6, 48, double=True), fps=14, loop=False)
    sheet.add_anim('fx/warcry_ring', _ring_burst([WHITE, hx('ffd166'), GOLD[2], GOLD[3], GOLD[4]], 5, 44), fps=14, loop=False)
    sheet.add_anim('fx/arcane_ring', _ring_burst(ARCANE, 6, 40), fps=14, loop=False)
    sheet.add_anim('fx/holy_ring', _ring_burst(HOLY, 6, 36), fps=12, loop=False)

    sheet.add_anim('fx/poison_cloud', _cloud(POISON, 6, 28), fps=9, loop=False)
    sheet.add_anim('fx/smoke', _cloud([STONE[1], STONE[2], STONE[3], STONE[4]], 5, 22), fps=10, loop=False)

    sheet.add_anim('fx/heal', _sparkle_rise(HOLY, 6, 18, 26), fps=10, loop=False)
    sheet.add_anim('fx/levelup', _ring_burst(GOLD, 8, 40, double=True), fps=11, loop=False)
    sheet.add_anim('fx/evolve', _explosion(HOLY, 8, 48), fps=10, loop=False)

    # arcane orb (orbiting familiar)
    out = []
    for f in range(4):
        c = Canvas(12, 12)
        c.disc(6, 6, 3 + 0.5 * (f % 2), with_a(ARCANE[3], 150))
        c.disc(6, 6, 2, ARCANE[4])
        c.dot(6, 6, ARCANE[5])
        c.dot(6 + [2, 0, -2, 0][f], 6 + [0, -2, 0, 2][f], with_a(ARCANE[5], 200))
        out.append(c)
    sheet.add_anim('fx/arcane_orb', out, fps=8, loop=True)

    # beam segment (tiled horizontally)
    out = []
    for f in range(3):
        c = Canvas(16, 12)
        c.rect(0, 4, 16, 4, with_a(ARCANE[3], 200))
        c.rect(0, 5, 16, 2, ARCANE[4])
        c.rect(0, 5 + (f % 2), 16, 1, ARCANE[5])
        for i in range(3):
            c.dot((i * 6 + f * 3) % 16, 3 + (i + f) % 2 * 6, with_a(ARCANE[4], 180))
        out.append(c)
    sheet.add_anim('fx/beam_seg', out, fps=14, loop=True)

    # blink flash
    out = []
    for f in range(4):
        c = Canvas(26, 30)
        t = f / 3
        for i in range(8):
            a = i * 0.8 + f
            c.line(13, 15, 13 + math.cos(a) * (4 + t * 9), 15 + math.sin(a) * (5 + t * 11),
                   with_a(ARCANE[3 + i % 2], int(220 * (1 - t))))
        c.disc(13, 15, max(0.8, 3 - f), with_a(ARCANE[5], int(255 * (1 - t * 0.8))))
        out.append(c)
    sheet.add_anim('fx/blink', out, fps=16, loop=False)

    # meteor + target marker
    out = []
    for f in range(3):
        c = Canvas(16, 24)
        c.disc(8, 18, 4, FIRE[3]); c.disc(7, 17, 2.4, FIRE[4]); c.dot(7, 17, FIRE[5])
        for i in range(6):
            c.disc(8 + ((i + f) % 3) - 1, 13 - i * 2, max(0.7, 2.4 - i * 0.4),
                   with_a(FIRE[2], 200 - i * 28))
        out.append(c)
    sheet.add_anim('fx/meteor', out, fps=12, loop=True)
    out = []
    for f in range(4):
        c = Canvas(28, 16)
        c.ring(14, 8, 9 + (f % 2), with_a(FIRE[3], 190), 1.4)
        # ellipse-squash: redraw as flat ring
        c2 = Canvas(28, 16)
        for y in range(16):
            for x in range(28):
                d = math.hypot((x - 14) / 1.7, (y - 8) * 1.25)
                if abs(d - (5.5 + (f % 2) * 0.7)) < 0.8:
                    c2.dot(x, y, with_a(FIRE[3], 200))
        _star(c2, 14, 8, 2 + f % 2, FIRE[4])
        out.append(c2)
    sheet.add_anim('fx/target_circle', out, fps=8, loop=True)

    # time warp field
    out = []
    for f in range(4):
        c = Canvas(56, 36)
        for y in range(36):
            for x in range(56):
                d = math.hypot((x - 28) / 1.65, (y - 18))
                if abs(d - 15) < 1.0:
                    c.dot(x, y, with_a(FROST[3], 150))
                elif d < 15 and (x + y * 2 + f * 2) % 9 == 0:
                    c.dot(x, y, with_a(FROST[4], 70))
        out.append(c)
    sheet.add_anim('fx/time_field', out, fps=6, loop=True)

    # summon circle
    out = []
    for f in range(5):
        c = Canvas(30, 18)
        for y in range(18):
            for x in range(30):
                d = math.hypot((x - 15) / 1.7, (y - 9))
                if abs(d - 7.5) < 0.8:
                    c.dot(x, y, with_a(POISON[3], 200))
        for i in range(5):
            a = i * 1.256 + f * 0.31
            c.dot(15 + math.cos(a) * 12.7, 9 + math.sin(a) * 7.4, POISON[4])
        out.append(c)
    sheet.add_anim('fx/summon_circle', out, fps=9, loop=True)

    # stealth puff
    sheet.add_anim('fx/stealth', _cloud([STONE[1], hx('3a3052'), hx('4c4066'), STONE[3]], 5, 26), fps=11, loop=False)

    # sparkle (secrets)
    out = []
    for f in range(4):
        c = Canvas(12, 12)
        _star(c, 6, 6, [1, 2, 3, 2][f], with_a(GOLD[4], 230))
        if f % 2:
            c.dot(2, 3, GOLD[3]); c.dot(9, 8, GOLD[3])
        out.append(c)
    sheet.add_anim('fx/sparkle', out, fps=7, loop=True)

    # dust step
    out = []
    for f in range(3):
        c = Canvas(10, 6)
        c.disc(3 - f, 4, 1.4 - f * 0.3, with_a(STONE[3], 140 - f * 40))
        c.disc(7 + f, 4, 1.2 - f * 0.3, with_a(STONE[3], 120 - f * 40))
        out.append(c)
    sheet.add_anim('fx/dust', out, fps=12, loop=False)

    # ghost trail body (used w/ modulate)
    c = Canvas(16, 20)
    c.ellipse(8, 10, 5, 8, with_a(WHITE, 110))
    sheet.add_image('fx/ghost', c)

    # blob shadow
    c = Canvas(18, 8)
    c.ellipse(9, 4, 7.5, 2.8, with_a(hx('0d0a14'), 110))
    sheet.add_image('fx/shadow_blob', c)

    # pickups: xp orb, coin
    out = []
    for f in range(4):
        c = Canvas(10, 10)
        c.disc(5, 5, 2.6 + 0.4 * (f % 2), with_a(POISON[3], 160))
        c.disc(5, 5, 1.6, POISON[4])
        c.dot(5, 4, hx('e2ff8a'))
        out.append(c)
    sheet.add_anim('fx/xp_orb', out, fps=8, loop=True)
    out = []
    for f in range(4):
        c = Canvas(10, 10)
        w = [4, 3, 1, 3][f]
        c.ellipse(5, 5, w / 2 + 0.6, 3.4, GOLD[2])
        c.ellipse(5, 5, max(0.5, w / 2 - 0.4), 2.4, GOLD[3])
        c.dot(5, 4, GOLD[4])
        out.append(c)
    sheet.add_anim('fx/coin', out, fps=9, loop=True)

    # generic item pickup twinkle backdrop
    out = []
    for f in range(4):
        c = Canvas(14, 14)
        c.ring(7, 7, 4 + (f % 2), with_a(WHITE, 90), 1.0)
        out.append(c)
    sheet.add_anim('fx/item_glow', out, fps=6, loop=True)

    # soft particle textures
    for nm, size in (('p_dot4', 4), ('p_dot8', 8), ('p_soft16', 16)):
        c = Canvas(size, size)
        r = size / 2
        for y in range(size):
            for x in range(size):
                d = math.hypot(x - r + 0.5, y - r + 0.5) / r
                if d < 1:
                    c.px[y, x] = (255, 255, 255, int(255 * (1 - d) ** 2))
        sheet.add_image('fx/' + nm, c)
    c = Canvas(8, 8)
    _star(c, 4, 4, 3, WHITE)
    sheet.add_image('fx/p_star', c)
