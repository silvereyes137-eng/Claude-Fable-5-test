"""Pet sprites: 4 species x (base 16x16, evolved 20x20). Side view facing right.
Anims: idle(4) walk(4) attack(4)."""
import math

from palette import (ARCANE, FIRE, FOLIAGE, FROST, GOLD, HOLY, OUTLINE, SHADOW,
                     hx, lighter, with_a)
from pixel import Canvas


def _imp(pose, evolved):
    s = 20 if evolved else 16
    c = Canvas(s, s)
    cx, cy = s // 2, s // 2 + 1 + pose.get('bob', 0)
    body = FIRE[2] if not evolved else FIRE[1]
    c.ellipse(cx, cy, 3.4 + evolved, 3.2 + evolved, body)
    c.ellipse(cx, cy - 1, 2.2 + evolved * 0.7, 1.8 + evolved * 0.5, FIRE[3])
    # horns + tail + wings
    c.line(cx - 2, cy - 3 - evolved, cx - 3, cy - 5 - evolved, FIRE[4])
    c.line(cx + 2, cy - 3 - evolved, cx + 3, cy - 5 - evolved, FIRE[4])
    w = pose.get('flap', 0)
    c.line(cx - 4 - evolved, cy - w, cx - 6 - evolved, cy - 2 - w, FIRE[1])
    c.line(cx - 4 - evolved, cy + 1, cx - 7 - evolved, cy + 3 - w, FIRE[1])
    c.line(cx + 3 + evolved, cy + 2, cx + 5 + evolved, cy + 4 - w, FIRE[2])  # tail
    c.dot(cx + 1, cy - 1, OUTLINE); c.dot(cx - 1, cy - 1, OUTLINE)
    if pose.get('throw'):
        c.disc(cx + 4 + evolved + pose['throw'], cy - 2, 1 + evolved * 0.5, FIRE[4])
        c.dot(cx + 4 + evolved + pose['throw'], cy - 2, FIRE[5])
    if evolved:  # flame crown
        for dx in (-2, 0, 2):
            c.dot(cx + dx, cy - 6, FIRE[4]); c.dot(cx + dx, cy - 7, FIRE[5])
    c.bevel(); c.outline()
    return c


def _sprite(pose, evolved):
    s = 20 if evolved else 16
    c = Canvas(s, s)
    cx, cy = s // 2, s // 2 + 1 + pose.get('bob', 0)
    c.ellipse(cx, cy, 3 + evolved, 3.4 + evolved, FOLIAGE[3])
    c.ellipse(cx, cy - 1, 2 + evolved * 0.7, 2 + evolved * 0.5, FOLIAGE[4])
    # leaf on head
    c.line(cx, cy - 4 - evolved, cx + 2, cy - 6 - evolved, FOLIAGE[2])
    c.dot(cx + 2, cy - 7 - evolved, FOLIAGE[4])
    c.dot(cx - 1, cy - 1, OUTLINE); c.dot(cx + 1, cy - 1, OUTLINE)
    c.dot(cx, cy + 1, hx('e85d4a'))  # little mouth
    legs = pose.get('legs', 0)
    c.dot(cx - 1 - legs, cy + 4 + evolved, FOLIAGE[2])
    c.dot(cx + 1 + legs, cy + 4 + evolved, FOLIAGE[2])
    if pose.get('throw'):
        c.ring(cx, cy, 4 + evolved + pose['throw'], with_a(HOLY[3], 150))
    if evolved:  # flower crown
        for dx, col in ((-2, hx('e87fb0')), (0, HOLY[3]), (2, hx('e87fb0'))):
            c.dot(cx + dx, cy - 5, col)
    c.bevel(); c.outline()
    return c


def _owl(pose, evolved):
    s = 20 if evolved else 16
    c = Canvas(s, s)
    cx, cy = s // 2, s // 2 + 1 + pose.get('bob', 0)
    c.ellipse(cx, cy, 3.2 + evolved, 3.6 + evolved, FROST[1])
    c.ellipse(cx, cy + 1, 2 + evolved * 0.6, 2.2 + evolved * 0.5, FROST[3])
    # wings
    w = pose.get('flap', 0)
    c.line(cx - 4 - evolved, cy - 1 - w * 2, cx - 2, cy + 1, FROST[2])
    c.line(cx + 4 + evolved, cy - 1 - w * 2, cx + 2, cy + 1, FROST[2])
    # face: big eyes + beak + ear tufts
    c.dot(cx - 1, cy - 2, hx('ffe88a')); c.dot(cx + 1, cy - 2, hx('ffe88a'))
    c.dot(cx - 1, cy - 2, OUTLINE) if pose.get('blink') else None
    c.dot(cx, cy - 1, GOLD[2])
    c.line(cx - 2, cy - 4 - evolved, cx - 3, cy - 5 - evolved, FROST[2])
    c.line(cx + 2, cy - 4 - evolved, cx + 3, cy - 5 - evolved, FROST[2])
    if pose.get('throw'):
        c.disc(cx + 4 + evolved + pose['throw'], cy - 1, 1, FROST[4])
    if evolved:  # ice crest
        for dx in (-2, 0, 2):
            c.dot(cx + dx, cy - 6, FROST[4])
        c.dot(cx, cy - 7, hx('e6fbff'))
    c.bevel(); c.outline()
    return c


def _cat(pose, evolved):
    s = 20 if evolved else 16
    c = Canvas(s, s)
    cx, cy = s // 2, s // 2 + 2 + pose.get('bob', 0)
    col = SHADOW[1] if not evolved else SHADOW[0]
    hi = SHADOW[3] if not evolved else ARCANE[3]
    # body low quadruped
    c.ellipse(cx - 1, cy, 3.6 + evolved, 2.2 + evolved * 0.5, col)
    c.ellipse(cx + 3 + evolved, cy - 2, 2, 1.8, col)
    # ears
    c.dot(cx + 2 + evolved, cy - 4, col); c.dot(cx + 4 + evolved, cy - 4, col)
    _e = hx('7fd0e8') if not evolved else hx('bd8af0')
    c.dot(cx + 3 + evolved, cy - 2, _e); c.dot(cx + 5 + evolved, cy - 2, _e)
    # legs + tail
    legs = pose.get('legs', 0)
    c.dot(cx - 3 + legs, cy + 2 + evolved, col); c.dot(cx + legs, cy + 2 + evolved, col)
    c.dot(cx + 2 - legs, cy + 2 + evolved, col); c.dot(cx + 4 - legs, cy + 2 + evolved, col)
    c.line(cx - 4 - evolved, cy - 1, cx - 6 - evolved, cy - 3 + legs, hi)
    if pose.get('throw'):  # pounce slash
        c.line(cx + 5 + evolved, cy - 3, cx + 7 + evolved, cy - 1, with_a(hi, 200))
        c.line(cx + 6 + evolved, cy - 3, cx + 8 + evolved, cy - 1, with_a(hi, 140))
    if evolved:
        c.dot(cx - 1, cy - 2, ARCANE[4])  # arcane marking
    c.bevel(); c.outline()
    return c


PETS = {'ember_imp': _imp, 'moss_sprite': _sprite, 'frost_owl': _owl, 'shadow_cat': _cat}
EVOLVED_NAME = {'ember_imp': 'infernal_imp', 'moss_sprite': 'grove_guardian',
                'frost_owl': 'blizzard_owl', 'shadow_cat': 'phantom_panther'}


def gen(sheet):
    for pid, fn in PETS.items():
        for evolved in (0, 1):
            name = EVOLVED_NAME[pid] if evolved else pid
            idle = [fn({'bob': b, 'flap': f}, evolved)
                    for b, f in ((0, 0), (1, 1), (0, 0), (1, 0))]
            walk = [fn({'bob': b, 'flap': f, 'legs': l}, evolved)
                    for b, f, l in ((0, 1, 1), (1, 0, 0), (0, 1, -1), (1, 0, 0))]
            atk = [fn({'throw': t, 'flap': 1}, evolved) for t in (0, 1, 2, 1)]
            sheet.add_anim(name + '/idle', idle, fps=6, loop=True)
            sheet.add_anim(name + '/walk', walk, fps=10, loop=True)
            sheet.add_anim(name + '/attack', atk, fps=12, loop=False)
