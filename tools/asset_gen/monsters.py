"""Monster sprites: 8 species + 7 bosses. Side view facing RIGHT (runtime flips).
Each species: idle/walk/attack/death (+ specials: shade phase, skeleton rise,
orc charge, necromancer cast). Bosses are accessorized, palette-shifted 2x scales."""
import math

from palette import (ARCANE, BONE, FIRE, GOLD, GREEN_SKIN, IRON, LEATHER,
                     OUTLINE, POISON, SHADOW, WATER, WOOD, darker, hx, lighter,
                     mix, with_a)
from pixel import Canvas

SLIME_COL = [hx('1a4a40'), hx('27705c'), hx('38a07a'), hx('5cd49a'), hx('a0f0c8')]
SPIDER_COL = [hx('241a2e'), hx('3a2a44'), hx('55405e'), hx('776080')]
WOLF_COL = [hx('3a3744'), hx('55525e'), hx('767380'), hx('9a97a4')]


def _eye(c, x, y, col=hx('e8484a')):
    c.dot(x, y, col)


# ----------------------------------------------------------------- goblin --
def goblin(pose, spec=None):
    spec = spec or {}
    g = spec.get('skin', GREEN_SKIN)
    c = Canvas(24, 24)
    bob = pose.get('bob', 0)
    legs = pose.get('legs', 0)
    th = pose.get('thrust', 0)
    dead = pose.get('dead', 0)
    if dead:
        c.ellipse(12, 19, 6 + dead, 2.5, g[2])
        c.disc(7, 18, 2.5, g[3])
        if dead < 3:
            c.dot(9, 17, OUTLINE)
        c.bevel(); c.outline()
        return c
    by = 12 + bob
    # legs
    c.rect(10 + legs, by + 5, 2, 4, g[1])
    c.rect(13 - legs, by + 5, 2, 4, g[1])
    # body + loincloth
    c.ellipse(12, by + 2, 4, 3.4, g[2])
    c.rect(9, by + 4, 7, 2, LEATHER[1])
    # head (big, with ears)
    hy = by - 6
    c.ellipse(13, hy + 2, 4, 3.6, g[3])
    c.line(9, hy + 1, 6, hy - 1, g[3])   # left ear
    c.line(10, hy, 8, hy - 3, g[3])
    _eye(c, 15, hy + 1)
    c.dot(16, hy + 3, BONE[4])            # tooth
    # arm + dagger
    ax = 16 + th
    c.dot(ax, by + 1, g[3])
    c.line(ax + 1, by + 1, ax + 3, by - 1, IRON[3])
    if spec.get('crown'):
        c.rect(11, hy - 3, 5, 2, GOLD[3])
        c.dot(11, hy - 4, GOLD[4]); c.dot(13, hy - 4, GOLD[4]); c.dot(15, hy - 4, GOLD[4])
    if spec.get('cape'):
        c.rect(7, by - 2, 3, 7, hx('8c2230'))
    c.bevel(); c.outline()
    return c


def goblin_anims(spec=None):
    return {
        'idle': ([goblin({'bob': b}, spec) for b in (0, 0, 1, 0)], 5, True),
        'walk': ([goblin({'legs': l, 'bob': b}, spec)
                  for l, b in ((0, 0), (1, 1), (0, 0), (-1, 1))], 10, True),
        'attack': ([goblin({'thrust': t}, spec) for t in (0, 1, 3, 1)], 12, False),
        'death': ([goblin({'dead': d}, spec) for d in (1, 2, 3, 3)], 8, False),
    }


# ------------------------------------------------------------------- wolf --
def wolf(pose, spec=None):
    spec = spec or {}
    col = spec.get('fur', WOLF_COL)
    c = Canvas(32, 24)
    bob = pose.get('bob', 0)
    ph = pose.get('legs', 0)
    lunge = pose.get('lunge', 0)
    dead = pose.get('dead', 0)
    if dead:
        c.ellipse(16, 19, 9, 3, col[1])
        c.ellipse(24, 18, 3.4, 2.6, col[2])
        c.line(8, 18, 5, 16, col[1])
        c.bevel(); c.outline()
        return c
    by = 14 + bob
    stretch = 2 if lunge else 0
    # slim sloping body, shoulders higher than rump
    c.ellipse(13, by, 6 + stretch, 2.8, col[1])
    c.ellipse(17 + stretch, by - 1, 3.2, 2.6, col[2])
    # neck + raised head
    hx_, hy_ = 21 + stretch + lunge * 2, by - 5 + (2 if lunge else 0)
    c.line(19 + stretch, by - 2, hx_, hy_ + 1, col[2])
    c.ellipse(hx_, hy_, 2.6, 2.2, col[2])
    c.line(hx_ + 2, hy_, hx_ + 5, hy_ + 1 + (1 if lunge else 0), col[2])  # snout
    c.dot(hx_ + 5, hy_ + 1 + (1 if lunge else 0), OUTLINE)                 # nose
    c.line(hx_ - 1, hy_ - 2, hx_ - 2, hy_ - 4, col[3])  # pointy ears
    c.line(hx_ + 1, hy_ - 2, hx_ + 2, hy_ - 4, col[3])
    _eye(c, hx_ + 1, hy_ - 1, hx('f5c542'))
    if lunge:
        c.line(hx_ + 2, hy_ + 2, hx_ + 4, hy_ + 3, BONE[4])  # open jaw fangs
    # 4 slim legs
    for i, lx in enumerate((9, 12, 17, 20)):
        off = [0, 1, 0, -1][(i + ph) % 4] if ph else 0
        c.line(lx + (stretch if i >= 2 else 0), by + 1,
               lx + off + (stretch if i >= 2 else -off), by + 6 - abs(off), col[0])
    # bushy tail
    tx = [0, 1, 0, -1][ph % 4] if ph else 0
    c.ellipse(6, by - 3 + tx, 2.4, 1.6, col[2])
    c.line(8, by - 1, 5, by - 3 + tx, col[1])
    c.bevel(); c.outline()
    return c


def wolf_anims(spec=None):
    return {
        'idle': ([wolf({'bob': b, 'legs': 0}, spec) for b in (0, 0, 1, 0)], 5, True),
        'walk': ([wolf({'legs': p, 'bob': p % 2}, spec) for p in (1, 2, 3, 4)], 12, True),
        'attack': ([wolf({'lunge': l}, spec) for l in (0, 1, 1, 0)], 12, False),
        'death': ([wolf({'dead': d}, spec) for d in (1, 1, 2, 2)], 8, False),
    }


# ------------------------------------------------------------------ slime --
def slime(pose, spec=None):
    spec = spec or {}
    col = spec.get('goo', SLIME_COL)
    c = Canvas(24, 20)
    sq = pose.get('squash', 0)     # -1 stretch up, +1 squash down
    th = pose.get('thrust', 0)
    dead = pose.get('dead', 0)
    if dead:
        c.ellipse(12, 17, min(9, 6 + dead), max(0.9, 2.6 - dead * 0.6), col[2])
        for i in range(dead * 2):
            a = i * 2.3
            c.dot(12 + math.cos(a) * min(8, 5 + dead), 17 + math.sin(a) * 1.4, col[3])
        c.bevel(); c.outline()
        return c
    rx, ry = 6 - sq, 4.6 + sq * 1.4 if sq < 0 else 4.6 - sq
    rx = 6 + sq * 1.6 if sq > 0 else 6 - sq
    cy = 14 + (sq if sq > 0 else 0)
    c.ellipse(12 + th, cy, rx, max(2.6, ry), col[2])
    c.ellipse(12 + th, cy - 1, rx * 0.62, max(1.6, ry * 0.55), col[3])
    c.dot(10 + th, cy - 2, col[4])  # shine
    _eye(c, 14 + th, cy - 1, OUTLINE)
    _eye(c, 11 + th, cy - 1, OUTLINE)
    if spec.get('crown'):
        c.rect(10 + th, cy - 7 + abs(sq), 5, 2, GOLD[3])
        for dx in (0, 2, 4):
            c.dot(10 + dx + th, cy - 8 + abs(sq), GOLD[4])
    c.bevel(); c.outline()
    return c


def slime_anims(spec=None):
    return {
        'idle': ([slime({'squash': s}, spec) for s in (0, 1, 0, -1)], 6, True),
        'walk': ([slime({'squash': s}, spec) for s in (1, 0, -1, 0)], 8, True),
        'attack': ([slime({'squash': s, 'thrust': t}, spec)
                    for s, t in ((1, 0), (-1, 1), (0, 3), (0, 1))], 12, False),
        'death': ([slime({'dead': d}, spec) for d in (1, 2, 3, 3)], 9, False),
    }


# --------------------------------------------------------------- skeleton --
def skeleton(pose, spec=None):
    spec = spec or {}
    b = spec.get('bone', BONE)
    c = Canvas(24, 26)
    bob = pose.get('bob', 0)
    legs = pose.get('legs', 0)
    swing = pose.get('swing')
    pile = pose.get('pile', 0)
    if pile:
        c.ellipse(12, 21, 6, 2, b[2])
        c.disc(9, 19, 2.4, b[3])
        c.dot(8, 19, OUTLINE)
        c.line(13, 20, 17, 19, b[2])
        c.line(12, 21, 16, 22, b[1])
        if pile == 1:
            c.disc(9, 16, 2.4, b[3])
        c.bevel(); c.outline()
        return c
    by = 11 + bob
    # legs
    c.line(10, by + 6, 9 - legs, by + 11, b[2])
    c.line(13, by + 6, 14 + legs, by + 11, b[2])
    # pelvis + spine + ribs
    c.rect(9, by + 5, 6, 2, b[2])
    c.line(12, by, 12, by + 5, b[3])
    for i in range(3):
        c.line(9, by + 1 + i * 2, 15, by + 1 + i * 2, b[2])
    # skull
    hy = by - 6
    c.round_rect(9, hy, 6, 5, b[3])
    c.rect(10, hy + 5, 4, 1, b[2])
    _eye(c, 13, hy + 2, OUTLINE); _eye(c, 10, hy + 2, OUTLINE)
    if spec.get('horns'):
        c.line(9, hy, 6, hy - 3, b[2]); c.line(14, hy, 17, hy - 3, b[2])
    # sword arm
    ang = swing if swing is not None else 30
    a = math.radians(ang)
    px, py = 15, by + 2
    c.line(px, py, px + math.cos(a) * 3, py + math.sin(a) * 3, b[2])
    c.line(px + math.cos(a) * 3, py + math.sin(a) * 3,
           px + math.cos(a) * 7, py + math.sin(a) * 7, hx('8a7e60'))
    c.bevel(); c.outline()
    return c


def skeleton_anims(spec=None):
    rise = [skeleton({'pile': 2}, spec), skeleton({'pile': 1}, spec),
            skeleton({'bob': 3}, spec), skeleton({'bob': 1}, spec), skeleton({}, spec)]
    return {
        'idle': ([skeleton({'bob': b}, spec) for b in (0, 0, 1, 0)], 4, True),
        'walk': ([skeleton({'legs': l, 'bob': abs(l)}, spec) for l in (0, 1, 0, -1)], 9, True),
        'attack': ([skeleton({'swing': s}, spec) for s in (-50, -15, 30, 65)], 12, False),
        'death': ([skeleton({'bob': 1}, spec), skeleton({'pile': 1}, spec),
                   skeleton({'pile': 2}, spec), skeleton({'pile': 2}, spec)], 9, False),
        'rise': (rise, 9, False),
    }


# ----------------------------------------------------------------- spider --
def spider(pose, spec=None):
    spec = spec or {}
    col = spec.get('chitin', SPIDER_COL)
    mark = spec.get('mark', hx('c03434'))
    c = Canvas(28, 20)
    ph = pose.get('legs', 0)
    rear = pose.get('rear', 0)
    dead = pose.get('dead', 0)
    if dead:
        c.ellipse(14, 15, 5, 2.6, col[1])
        for i in range(8):
            a = math.radians(i * 45 + 22)
            c.line(14 + math.cos(a) * 3, 15, 14 + math.cos(a) * 5.5,
                   15 - abs(math.sin(a)) * (3 - dead), col[1])
        c.bevel(); c.outline()
        return c
    by = 12 - rear * 2
    # abdomen + head
    c.ellipse(11, by, 5.4, 3.8, col[1])
    c.ellipse(11, by - 1, 3.4, 2.2, col[2])
    c.dot(11, by - 1, mark); c.dot(12, by, mark)
    c.ellipse(18, by + 1 + rear, 2.8, 2.2, col[2])
    _eye(c, 19, by + rear); _eye(c, 17, by + rear)
    c.dot(20, by + 2 + rear, BONE[4])  # fang
    # 8 long arched legs
    for i in range(4):
        lx = 8 + i * 4
        off = [0, 1, 0, -1][(i + ph) % 4] if ph else 0
        ly = by + 1
        c.line(lx, ly, lx - 3 + off, ly + 5 - rear, col[2])
        c.line(lx + 1, ly, lx + 4 - off, ly + 5 - rear, col[2])
    c.bevel(); c.outline()
    return c


def spider_anims(spec=None):
    return {
        'idle': ([spider({'legs': 0}, spec), spider({'rear': 0}, spec),
                  spider({'legs': 2}, spec), spider({'rear': 0}, spec)], 4, True),
        'walk': ([spider({'legs': p}, spec) for p in (1, 2, 3, 4)], 14, True),
        'attack': ([spider({'rear': r}, spec) for r in (0, 1, 1, 0)], 12, False),
        'death': ([spider({'dead': d}, spec) for d in (1, 1, 2, 2)], 8, False),
    }


# -------------------------------------------------------------------- orc --
def orc(pose, spec=None):
    spec = spec or {}
    g = spec.get('skin', [hx('2a3d2a'), hx('3d5538'), hx('567a48'), hx('789c5c'), hx('a0bc78')])
    c = Canvas(28, 30)
    bob = pose.get('bob', 0)
    legs = pose.get('legs', 0)
    swing = pose.get('swing')
    lean = pose.get('lean', 0)
    dead = pose.get('dead', 0)
    if dead:
        c.ellipse(14, 24, 8, 3.2, g[2])
        c.disc(7, 23, 3, g[3])
        c.line(18, 22, 23, 21, WOOD[2])
        c.bevel(); c.outline()
        return c
    by = 13 + bob
    # legs
    c.rect(10 + legs, by + 8, 3, 6, LEATHER[1])
    c.rect(15 - legs, by + 8, 3, 6, LEATHER[1])
    c.rect(9 + legs, by + 12, 4, 2, LEATHER[0])
    c.rect(15 - legs, by + 12, 4, 2, LEATHER[0])
    # huge torso
    c.ellipse(14 + lean, by + 3, 7, 5.6, g[2])
    c.rect(8 + lean, by + 6, 13, 2, LEATHER[2])     # belt
    c.dot(14 + lean, by + 6, GOLD[3])
    c.rect(8 + lean, by - 1, 5, 3, IRON[2])         # shoulder plate
    # head w/ tusks
    hy = by - 5
    c.round_rect(12 + lean, hy, 7, 6, g[3])
    _eye(c, 17 + lean, hy + 2)
    c.dot(18 + lean, hy + 5, BONE[4]); c.dot(15 + lean, hy + 5, BONE[4])
    if spec.get('helm'):
        c.rect(12 + lean, hy - 1, 7, 2, IRON[2])
        c.line(12 + lean, hy - 1, 10 + lean, hy - 4, BONE[3])
        c.line(18 + lean, hy - 1, 20 + lean, hy - 4, BONE[3])
    # axe arm
    ang = swing if swing is not None else -20
    a = math.radians(ang)
    px, py = 20 + lean, by + 2
    c.line(px, py, px + math.cos(a) * 5, py + math.sin(a) * 5, WOOD[3])
    ex, ey = px + math.cos(a) * 6, py + math.sin(a) * 6
    c.ellipse(ex, ey, 2.6, 2, IRON[3])
    c.bevel(); c.outline()
    return c


def orc_anims(spec=None):
    return {
        'idle': ([orc({'bob': b}, spec) for b in (0, 0, 1, 0)], 4, True),
        'walk': ([orc({'legs': l, 'bob': abs(l)}, spec) for l in (0, 1, 0, -1)], 7, True),
        'attack': ([orc({'swing': s}, spec) for s in (-100, -120, -40, 35, 55)], 11, False),
        'charge': ([orc({'lean': 2, 'legs': l, 'bob': abs(l)}, spec) for l in (1, -1)], 10, True),
        'death': ([orc({'bob': 2}, spec), orc({'dead': 1}, spec),
                   orc({'dead': 2}, spec), orc({'dead': 2}, spec)], 8, False),
    }


# ------------------------------------------------------------------ shade --
def shade(pose, spec=None):
    spec = spec or {}
    sh = spec.get('mist', SHADOW)
    eye = spec.get('eye', hx('7fd0e8'))
    c = Canvas(24, 28)
    bob = pose.get('bob', 0)
    claws = pose.get('claws', 0)
    fade = pose.get('fade', 0)
    sway = pose.get('sway', 0)
    body_a = max(30, 185 - fade * 50)
    by = 10 + bob
    # wispy body (translucent)
    c.ellipse(12, by + 4, 5.4, 7, with_a(sh[2], body_a))
    c.ellipse(12, by + 1, 4.6, 4, with_a(sh[3], body_a))
    # tail wisps
    for i, tx in enumerate((8, 12, 16)):
        c.line(tx, by + 9, tx + sway * (1 if i % 2 else -1), by + 12 + i % 2,
               with_a(sh[2], max(20, body_a - 60)))
    # hood + glowing eyes
    c.ellipse(12, by - 1, 3.6, 2.8, with_a(sh[1], min(230, body_a + 40)))
    if fade < 3:
        c.dot(10, by - 1, eye); c.dot(14, by - 1, eye)
        c.dot(10, by - 2, with_a(eye, 120)); c.dot(14, by - 2, with_a(eye, 120))
    if claws:
        for s_ in (-1, 1):
            cxx = 12 + s_ * (5 + claws)
            c.line(cxx, by + 3, cxx + s_ * 2, by + 1, with_a(sh[4], body_a))
            c.line(cxx, by + 4, cxx + s_ * 3, by + 4, with_a(sh[4], body_a))
    if spec.get('crown'):
        c.rect(10, by - 5, 5, 2, with_a(hx('5c359c'), 220))
        c.dot(10, by - 6, ARCANE[4]); c.dot(12, by - 6, ARCANE[4]); c.dot(14, by - 6, ARCANE[4])
    c.outline(with_a(OUTLINE, 110))
    return c


def shade_anims(spec=None):
    return {
        'idle': ([shade({'bob': b, 'sway': s}, spec)
                  for b, s in ((0, 0), (1, 1), (0, 0), (1, -1))], 5, True),
        'walk': ([shade({'bob': b, 'sway': s}, spec)
                  for b, s in ((0, 1), (1, 0), (0, -1), (1, 0))], 7, True),
        'attack': ([shade({'claws': cl}, spec) for cl in (0, 1, 2, 1)], 12, False),
        'phase': ([shade({'fade': f}, spec) for f in (1, 2, 3, 2)], 8, False),
        'death': ([shade({'fade': f, 'bob': f}, spec) for f in (0, 1, 2, 3)], 8, False),
    }


# ------------------------------------------------------------ necromancer --
def necromancer(pose, spec=None):
    spec = spec or {}
    robe = spec.get('robe', [hx('1c1526'), hx('2c2138'), hx('3e2f4d'), hx('554263')])
    glow = spec.get('glow', POISON)
    c = Canvas(24, 28)
    bob = pose.get('bob', 0)
    raise_ = pose.get('raise', 0)
    legs = pose.get('legs', 0)
    dead = pose.get('dead', 0)
    hover = spec.get('hover', False)
    if dead:
        c.ellipse(12, 22, 7, 2.6, robe[2])
        c.disc(7, 21, 2.4, BONE[3])
        c.line(14, 21, 19, 20, WOOD[2])
        c.bevel(); c.outline()
        return c
    by = 10 + bob
    # robe body
    bot = 22 if not hover else 20
    for i in range(bot - by - 2):
        w = 4 + i * 0.55
        c.line(12 - w / 2, by + 2 + i, 12 + w / 2, by + 2 + i, robe[2])
    c.rect(8, bot - 2, 9, 1, robe[1])
    if not hover and legs:
        c.dot(10 + legs, bot - 1, robe[0]); c.dot(14 - legs, bot - 1, robe[0])
    c.rect(9, by + 2, 7, 3, robe[3])  # shoulders
    # hood + skull face
    hy = by - 4
    c.ellipse(12, hy + 2, 4, 3.4, robe[3])
    c.round_rect(10, hy + 1, 5, 4, BONE[3] if spec.get('skull_face') else mix(BONE[3], robe[3], 0.4))
    _eye(c, 11, hy + 2, glow[3]); _eye(c, 13, hy + 2, glow[3])
    if spec.get('crown'):
        c.rect(10, hy - 2, 5, 2, GOLD[3])
        c.dot(10, hy - 3, GOLD[4]); c.dot(12, hy - 3, GOLD[4]); c.dot(14, hy - 3, GOLD[4])
    # staff with skull orb
    sx = 17
    top = by - 3 - raise_ * 2
    c.line(sx, by + 8, sx + 1, top + 2, WOOD[2])
    c.disc(sx + 1, top, 1.6 + raise_ * 0.5, glow[3])
    c.dot(sx + 1, top, glow[4])
    if raise_ >= 2:
        c.ring(sx + 1, top, 3.5, with_a(glow[3], 110))
    c.bevel(light_amt=0.18, dark_amt=0.3)
    c.outline()
    return c


def necromancer_anims(spec=None):
    return {
        'idle': ([necromancer({'bob': b}, spec) for b in (0, 0, 1, 0)], 4, True),
        'walk': ([necromancer({'legs': l, 'bob': abs(l)}, spec) for l in (1, 0, -1, 0)], 8, True),
        'attack': ([necromancer({'raise': r}, spec) for r in (0, 1, 2, 2, 1)], 11, False),
        'death': ([necromancer({'bob': 2}, spec), necromancer({'dead': 1}, spec),
                   necromancer({'dead': 2}, spec), necromancer({'dead': 2}, spec)], 8, False),
    }


# --------------------------------------------------------------- assembly --
SPECIES = {
    'goblin': goblin_anims, 'wolf': wolf_anims, 'slime': slime_anims,
    'skeleton': skeleton_anims, 'spider': spider_anims, 'orc': orc_anims,
    'shade': shade_anims, 'necromancer': necromancer_anims,
}

BOSSES = {
    'warchief': ('goblin', {'crown': True, 'cape': True}),
    'slime_mother': ('slime', {'crown': True,
                               'goo': [hx('4a1a40'), hx('70275c'), hx('a0387a'), hx('d45c9a'), hx('f0a0c8')]}),
    'bone_colossus': ('skeleton', {'horns': True}),
    'orc_warlord': ('orc', {'helm': True,
                            'skin': [hx('3d2a2a'), hx('553838'), hx('7a4848'), hx('9c5c5c'), hx('bc7878')]}),
    'broodmother': ('spider', {'mark': hx('e04f2e'),
                               'chitin': [hx('2e1a2e'), hx('442a44'), hx('5e4060'), hx('806080')]}),
    'shade_lord': ('shade', {'crown': True, 'eye': hx('e04f2e'),
                             'mist': [hx('22152e'), hx('362247'), hx('4e3268'), hx('6e4a92'), hx('9a70c4')]}),
    'lich': ('necromancer', {'crown': True, 'skull_face': True, 'hover': True,
                             'glow': ARCANE}),
}

# slimeling: small slime for split mechanic
def slimeling_anims():
    spec = {'goo': SLIME_COL}
    def small(p):
        return slime(p, spec)
    frames = {
        'idle': ([small({'squash': s}) for s in (0, 1, 0, -1)], 7, True),
        'walk': ([small({'squash': s}) for s in (1, 0, -1, 0)], 10, True),
        'attack': ([small({'squash': s, 'thrust': t})
                    for s, t in ((1, 0), (-1, 1), (0, 2), (0, 1))], 12, False),
        'death': ([small({'dead': d}) for d in (1, 2, 3, 3)], 10, False),
    }
    # shrink frames to 2/3 by nearest resampling through scaled canvas trick
    out = {}
    for k, (fl, fps, loop) in frames.items():
        sm = []
        for f in fl:
            t = Canvas(16, 14)
            for y in range(14):
                for x in range(16):
                    sy, sx = min(19, int(y * 20 / 14)), min(23, int(x * 24 / 16))
                    p = f.px[sy, sx]
                    if p[3] > 60:
                        t.px[y, x] = p
            sm.append(t)
        out[k] = (sm, fps, loop)
    return out


def gen(sheet):
    for sid, fn in SPECIES.items():
        for anim, (frames, fps, loop) in fn().items():
            sheet.add_anim('%s/%s' % (sid, anim), frames, fps=fps, loop=loop)
    for anim, (frames, fps, loop) in slimeling_anims().items():
        sheet.add_anim('slimeling/%s' % anim, frames, fps=fps, loop=loop)
    for bid, (base, spec) in BOSSES.items():
        for anim, (frames, fps, loop) in SPECIES[base](spec).items():
            big = [f.scaled(2) for f in frames]
            sheet.add_anim('%s/%s' % (bid, anim), big, fps=max(4, fps - 2), loop=loop)
