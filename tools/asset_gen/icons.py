"""16x16 icons: 20 class skills, 10 status effects, ~45 items."""
import math

from palette import (ARCANE, BONE, FIRE, FOLIAGE, FROST, GOLD, HOLY, IRON,
                     LEATHER, MP_COL, OUTLINE, POISON, SHADOW, STONE, WHITE,
                     WOOD, darker, hx, lighter, mix, with_a)
from pixel import Canvas

S = 16


def _base():
    return Canvas(S, S)


def _finish(c):
    c.outline()
    return c


def _sword_icon(tier):
    c = _base()
    blade = [IRON[2], IRON[3], GOLD[3]][tier]
    c.line(3, 12, 11, 4, blade, 2)
    c.dot(12, 3, lighter(blade, 0.4))
    c.line(9, 11, 12, 14, WOOD[2])
    c.line(8, 8, 12, 12, [LEATHER[2], GOLD[2], ARCANE[3]][tier])
    if tier == 2:
        c.dot(6, 9, HOLY[3])
    return _finish(c)


def _staff_icon(tier, ramp):
    c = _base()
    c.line(5, 14, 10, 5, WOOD[2 + (tier > 0)])
    c.disc(11, 4, 2 + tier * 0.4, ramp[3])
    c.dot(11, 4, ramp[-1])
    if tier >= 1:
        c.ring(11, 4, 3.4, with_a(ramp[3], 120), 1.0)
    return _finish(c)


def _dagger_icon(tier):
    c = _base()
    blade = [IRON[2], IRON[3], SHADOW[4]][tier]
    c.line(5, 11, 10, 6, blade, 2)
    c.dot(11, 5, lighter(blade, 0.3))
    c.line(4, 12, 6, 14, LEATHER[2])
    if tier == 2:
        c.dot(8, 8, POISON[3])
    return _finish(c)


def _armor_icon(heavy, tier):
    c = _base()
    col = (IRON if heavy else [LEATHER[0], LEATHER[1], LEATHER[2], LEATHER[3]])
    main = col[1 + tier // 2]
    c.rect(4, 4, 8, 8, main)
    c.rect(3, 4, 2, 4, main); c.rect(11, 4, 2, 4, main)
    c.rect(6, 4, 4, 2, darker(main, 0.7))
    c.rect(4, 4, 8, 1, lighter(main, 0.25))
    for i in range(2):
        c.rect(5 + i * 5, 12, 2, 2, darker(main, 0.7))
    if tier == 2:
        c.dot(8, 8, GOLD[3])
    return _finish(c)


def _helm_icon(tier):
    c = _base()
    main = IRON[2 + tier]
    c.disc(8, 7, 4.4, main)
    c.rect(4, 7, 9, 3, main)
    c.rect(7, 8, 2, 4, darker(main, 0.6))
    c.rect(4, 4, 8, 1, lighter(main, 0.3))
    if tier:
        c.rect(7, 1, 2, 3, hx('c03434'))
    return _finish(c)


def _boots_icon(tier):
    c = _base()
    main = LEATHER[1 + tier]
    c.rect(4, 4, 3, 8, main); c.rect(4, 11, 6, 3, main)
    c.rect(9, 6, 3, 6, darker(main, 0.85)); c.rect(9, 11, 5, 3, darker(main, 0.85))
    c.rect(4, 4, 3, 1, lighter(main, 0.25))
    return _finish(c)


def _ring_icon(ramp):
    c = _base()
    c.ring(8, 9, 4, GOLD[3], 1.8)
    c.disc(8, 4, 1.8, ramp[3]); c.dot(8, 4, ramp[-1])
    return _finish(c)


def _amulet_icon(ramp):
    c = _base()
    c.ring(8, 6, 4.4, GOLD[2], 1.0)
    c.disc(8, 10, 2.4, ramp[3]); c.dot(7, 9, ramp[-1])
    return _finish(c)


def _potion_icon(col, small):
    c = _base()
    r = 3.4 if small else 4.4
    c.disc(8, 10, r, col)
    c.rect(7, 3, 2, 4, hx('bfe6f2'))
    c.rect(6, 3, 4, 1, WOOD[2])
    c.dot(7, 9, lighter(col, 0.45))
    return _finish(c)


def _food_icon(kind):
    c = _base()
    if kind == 'bread':
        c.ellipse(8, 9, 5, 3.2, hx('c49464'))
        c.ellipse(7, 8, 3, 1.8, hx('e8c87e'))
        for x in (5, 8, 11):
            c.dot(x, 9, hx('80543a'))
    else:
        c.ellipse(8, 8, 4, 3, hx('a4543a'))
        c.line(11, 11, 13, 13, BONE[3]); c.dot(13, 13, BONE[4])
        c.dot(7, 7, hx('c87850'))
    return _finish(c)


def _egg_icon(ramp):
    c = _base()
    c.ellipse(8, 9, 3.6, 4.6, ramp[3])
    c.ellipse(7, 7, 1.6, 2, lighter(ramp[3], 0.35))
    c.dot(9, 11, darker(ramp[3], 0.75))
    return _finish(c)


def _sigil_icon(ramp):
    c = _base()
    c.disc(8, 8, 5, ramp[2])
    c.ring(8, 8, 5, darker(ramp[2], 0.6), 1.2)
    c.line(8, 4, 8, 12, ramp[-1]); c.line(4, 8, 12, 8, ramp[-1])
    c.dot(8, 8, WHITE)
    return _finish(c)


def _mat_icon(kind):
    c = _base()
    if kind == 'pelt':
        c.ellipse(8, 8, 4.4, 4, hx('767380'))
        c.line(4, 5, 3, 3, hx('767380')); c.line(12, 5, 13, 3, hx('767380'))
        c.dot(8, 8, hx('9a97a4'))
    elif kind == 'ear':
        c.line(6, 12, 9, 4, FOLIAGE[3], 2); c.dot(9, 4, FOLIAGE[4]); c.dot(7, 11, FOLIAGE[2])
    elif kind == 'fang':
        for i in range(7):
            w = max(1, 4 - i // 2)
            c.rect(7 - w // 2 + i // 3, 3 + i, w, 1, BONE[4 if i < 3 else 3])
    elif kind == 'web':
        for i in range(4):
            a = i * 0.785
            c.line(8, 8, 8 + math.cos(a) * 5.5, 8 + math.sin(a) * 5.5, BONE[2])
        c.ring(8, 8, 3, BONE[3], 1.0); c.ring(8, 8, 5.4, BONE[2], 1.0)
    elif kind == 'dust':
        for x, y in ((5, 10), (8, 7), (11, 10), (7, 11), (10, 12)):
            c.dot(x, y, SHADOW[4]); c.dot(x, y - 1, SHADOW[3])
    elif kind == 'essence':
        c.disc(8, 8, 3.4, with_a(SHADOW[3], 200)); c.disc(8, 8, 1.8, SHADOW[4]); c.dot(8, 7, SHADOW[5])
    elif kind == 'bone':
        c.line(4, 11, 11, 4, BONE[3], 2)
        c.disc(3, 11, 1.4, BONE[4]); c.disc(5, 13, 1.4, BONE[4])
        c.disc(11, 3, 1.4, BONE[4]); c.disc(13, 5, 1.4, BONE[4])
    elif kind == 'gem':
        for i in range(8):
            w = min(9, 2 + i * 2) if i < 4 else max(1, 17 - i * 2 - 4)
            c.rect(8 - w // 2, 3 + i, w, 1, ARCANE[3] if i % 2 else ARCANE[4])
        c.dot(7, 5, ARCANE[5])
    elif kind == 'scroll':
        c.rect(4, 3, 8, 10, BONE[4])
        c.rect(4, 3, 8, 1, BONE[2]); c.rect(4, 12, 8, 1, BONE[2])
        for y in (5, 7, 9):
            c.line(6, y, 10, y, STONE[2])
    elif kind == 'venom':
        c.disc(8, 9, 3.4, POISON[2]); c.dot(7, 8, POISON[4])
        c.rect(7, 4, 2, 3, POISON[3])
    return _finish(c)


# ------------------------------------------------------------ skill icons --
def _skill(name):
    c = _base()
    if name == 'slash':
        for i in range(14):
            t = i / 13; a = -2.2 + t * 1.6
            c.dot(8 + math.cos(a) * 5.5, 8 + math.sin(a) * 5.5, with_a(WHITE, int(250 * math.sin(t * 3.14))))
        c.line(4, 11, 11, 4, IRON[4])
    elif name == 'bash':
        c.rect(4, 3, 7, 6, IRON[3])
        for i in range(3):
            c.rect(4 + i, 9 + i, 7 - i * 2, 1, IRON[3])
        c.rect(4, 3, 7, 1, IRON[4])
        for a_ in (0.5, 1.0, 1.5):
            c.dot(12 + math.cos(a_) * 2, 5 - math.sin(a_) * 3, GOLD[4])
    elif name == 'whirlwind':
        for i in range(20):
            t = i / 19; a = t * 6.0
            r = 2 + t * 4.5
            c.dot(8 + math.cos(a) * r, 8 + math.sin(a) * r * 0.8, with_a(IRON[4], int(255 * t)))
        c.dot(8, 8, IRON[4])
    elif name == 'warcry':
        c.disc(8, 9, 3, hx('cf8a62'))
        c.rect(6, 10, 4, 2, OUTLINE)
        for r in (4.5, 6.5):
            c.ring(8, 9, r, with_a(GOLD[3], 160), 1.0)
    elif name == 'charge':
        for i in range(3):
            c.line(2 + i * 2, 4 + i * 3, 6 + i * 2, 4 + i * 3, with_a(IRON[4], 120 + i * 40))
        c.disc(10, 8, 3.4, hx('8c2230'))
        c.line(12, 6, 14, 4, GOLD[3])
    elif name == 'firebolt':
        c.disc(9, 7, 3, FIRE[3]); c.disc(9, 7, 1.6, FIRE[4]); c.dot(9, 7, FIRE[5])
        c.line(3, 12, 6, 9, FIRE[2], 2)
    elif name == 'fireball':
        c.disc(8, 8, 4.4, FIRE[2]); c.disc(8, 8, 3, FIRE[3]); c.disc(7, 7, 1.6, FIRE[4]); c.dot(7, 7, FIRE[5])
        for a_ in (2.4, 3.4, 4.2):
            c.dot(8 + math.cos(a_) * 6, 8 + math.sin(a_) * 6, FIRE[3])
    elif name == 'frostnova':
        for r in (2.5, 5):
            c.ring(8, 8, r, FROST[3], 1.3)
        for i in range(6):
            a = i * 1.05
            c.dot(8 + math.cos(a) * 6.4, 8 + math.sin(a) * 6.4, FROST[4])
    elif name == 'flamewave':
        for i in range(5):
            c.line(3 + i * 2.4, 12, 5 + i * 2.4, 5 + (i % 2) * 2, FIRE[2 + i % 3], 2)
    elif name == 'meteor':
        c.disc(10, 6, 3, FIRE[3]); c.dot(9, 5, FIRE[5])
        c.line(3, 13, 7, 9, FIRE[2], 2)
        c.line(12, 12, 14, 14, FIRE[4])
    elif name == 'arcanebolt':
        c.disc(8, 8, 3, ARCANE[3]); c.disc(8, 8, 1.6, ARCANE[4]); c.dot(8, 8, ARCANE[5])
        c.line(3, 13, 5, 11, ARCANE[2], 2)
    elif name == 'blink':
        c.ellipse(5, 8, 2, 4, with_a(ARCANE[3], 150))
        c.ellipse(11, 8, 2, 4, ARCANE[4])
        c.line(7, 8, 9, 8, ARCANE[5])
    elif name == 'orbs':
        for i, a_ in enumerate((0.5, 2.6, 4.7)):
            c.disc(8 + math.cos(a_) * 4.4, 8 + math.sin(a_) * 4.4, 1.8, ARCANE[3 + i % 2])
        c.ring(8, 8, 4.4, with_a(ARCANE[2], 120), 1.0)
    elif name == 'timewarp':
        c.ring(8, 8, 5.4, FROST[3], 1.4)
        c.line(8, 8, 8, 4, WHITE); c.line(8, 8, 11, 9, WHITE)
        c.dot(8, 8, GOLD[4])
    elif name == 'beam':
        c.rect(2, 6, 12, 4, with_a(ARCANE[3], 200))
        c.rect(2, 7, 12, 2, ARCANE[4])
        c.rect(2, 7, 12, 1, ARCANE[5])
        c.disc(3, 8, 2.4, ARCANE[4])
    elif name == 'stab':
        c.line(4, 12, 9, 7, IRON[4], 2); c.dot(10, 6, WHITE)
        c.line(8, 12, 11, 9, with_a(IRON[3], 150), 2)
    elif name == 'shadowstep':
        c.ellipse(5, 9, 2.4, 4, with_a(SHADOW[3], 160))
        c.ellipse(11, 7, 2.4, 4, SHADOW[4])
        c.dot(11, 5, hx('7fd0e8'))
    elif name == 'fanknives':
        for a_ in (-1.1, -0.55, 0, 0.55, 1.1):
            c.line(8, 12, 8 + math.sin(a_) * 6, 12 - math.cos(a_) * 8, IRON[3])
            c.dot(8 + math.sin(a_) * 6, 12 - math.cos(a_) * 8, IRON[4])
    elif name == 'smokeveil':
        for i, (x, y, r) in enumerate(((5, 10, 2.6), (9, 8, 3), (11, 11, 2.2), (7, 6, 2))):
            c.disc(x, y, r, with_a(STONE[2 + i % 2], 190))
        c.dot(10, 5, hx('7fd0e8'))
    elif name == 'eviscerate':
        c.line(3, 4, 12, 13, BLOODY := hx('d6404a'), 2)
        c.line(12, 4, 3, 13, BLOODY, 2)
        c.dot(8, 8, WHITE)
    return _finish(c)


SKILLS = ('slash', 'bash', 'whirlwind', 'warcry', 'charge',
          'firebolt', 'fireball', 'frostnova', 'flamewave', 'meteor',
          'arcanebolt', 'blink', 'orbs', 'timewarp', 'beam',
          'stab', 'shadowstep', 'fanknives', 'smokeveil', 'eviscerate')


# ----------------------------------------------------------- status icons --
def _status(name):
    c = Canvas(12, 12)
    if name == 'burn':
        for i in range(7):
            w = max(1, 4 - i // 2)
            c.rect(6 - w // 2 + (i % 2 if i > 3 else 0), 10 - i, w, 1, FIRE[2 + min(3, i // 2)])
    elif name == 'chill':
        for a_ in range(6):
            a = a_ * 1.05
            c.line(6, 6, 6 + math.cos(a) * 4.4, 6 + math.sin(a) * 4.4, FROST[3])
        c.dot(6, 6, FROST[4])
    elif name == 'poison':
        c.disc(6, 7, 3, POISON[2]); c.dot(5, 6, POISON[4]); c.rect(5, 2, 2, 3, POISON[3])
    elif name == 'stun':
        for i, a_ in enumerate((0, 2.1, 4.2)):
            c.dot(6 + math.cos(a_) * 4, 5 + math.sin(a_) * 2.4, GOLD[4])
        c.line(5, 8, 7, 10, GOLD[3])
    elif name == 'weaken':
        c.rect(3, 3, 6, 5, IRON[2])
        c.line(3, 8, 6, 10, IRON[2]); c.line(9, 8, 6, 10, IRON[2])
        c.line(4, 2, 8, 9, hx('d6404a'))
    elif name == 'might':
        c.disc(6, 6, 3.4, hx('c03434')); c.rect(4, 4, 5, 2, hx('e85d4a'))
        c.line(2, 9, 4, 7, hx('c03434'), 2)
    elif name == 'haste':
        for i in range(3):
            c.line(2, 3 + i * 3, 7 + i, 3 + i * 3, hx('7fd0e8'))
        c.line(8, 2, 11, 6, WHITE); c.line(11, 6, 8, 10, WHITE)
    elif name == 'regen':
        c.line(3, 6, 6, 3, FOLIAGE[4]); c.line(6, 3, 9, 6, FOLIAGE[4])
        c.rect(5, 3, 2, 7, FOLIAGE[3]); c.dot(6, 9, FOLIAGE[4])
    elif name == 'stealth':
        c.disc(6, 6, 4, with_a(STONE[2], 160)); c.dot(5, 5, hx('7fd0e8')); c.dot(8, 5, hx('7fd0e8'))
    elif name == 'shieldup':
        c.rect(3, 2, 6, 5, GOLD[3])
        for i in range(3):
            c.rect(3 + i, 7 + i, 6 - i * 2, 1, GOLD[3])
        c.dot(6, 5, GOLD[4])
    c.outline()
    return c


STATUSES = ('burn', 'chill', 'poison', 'stun', 'weaken', 'might', 'haste',
            'regen', 'stealth', 'shieldup')


def gen(sheet):
    for sname in SKILLS:
        sheet.add_image('icon/skill_' + sname, _skill(sname))
    for st in STATUSES:
        sheet.add_image('icon/status_' + st, _status(st))

    for t in range(3):
        sheet.add_image('icon/sword_%d' % t, _sword_icon(t))
        sheet.add_image('icon/staff_fire_%d' % t, _staff_icon(t, FIRE))
        sheet.add_image('icon/staff_arcane_%d' % t, _staff_icon(t, ARCANE))
        sheet.add_image('icon/dagger_%d' % t, _dagger_icon(t))
        sheet.add_image('icon/armor_light_%d' % t, _armor_icon(False, t))
        sheet.add_image('icon/armor_heavy_%d' % t, _armor_icon(True, t))
    for t in range(2):
        sheet.add_image('icon/helm_%d' % t, _helm_icon(t))
        sheet.add_image('icon/boots_%d' % t, _boots_icon(t))
    for nm, ramp in (('ring_red', FIRE), ('ring_blue', FROST), ('ring_purple', ARCANE)):
        sheet.add_image('icon/' + nm, _ring_icon(ramp))
    for nm, ramp in (('amulet_gold', HOLY), ('amulet_green', POISON), ('amulet_dark', SHADOW)):
        sheet.add_image('icon/' + nm, _amulet_icon(ramp))

    sheet.add_image('icon/potion_hp', _potion_icon(hx('c03434'), True))
    sheet.add_image('icon/potion_hp_l', _potion_icon(hx('c03434'), False))
    sheet.add_image('icon/potion_mp', _potion_icon(hx('3a6ab0'), True))
    sheet.add_image('icon/food_bread', _food_icon('bread'))
    sheet.add_image('icon/food_meat', _food_icon('meat'))

    for nm, ramp in (('egg_ember', FIRE), ('egg_moss', FOLIAGE), ('egg_frost', FROST), ('egg_shadow', SHADOW)):
        sheet.add_image('icon/' + nm, _egg_icon(ramp))
    for nm, ramp in (('sigil_dawn', GOLD), ('sigil_stone', [STONE[1], STONE[2], STONE[3], STONE[4], WHITE]), ('sigil_stars', ARCANE)):
        sheet.add_image('icon/' + nm, _sigil_icon(ramp))

    for mat in ('pelt', 'ear', 'fang', 'web', 'dust', 'essence', 'bone', 'gem', 'scroll', 'venom'):
        sheet.add_image('icon/mat_' + mat, _mat_icon(mat))
    sheet.add_image('icon/key', _glyph_key())


def _glyph_key():
    c = _base()
    c.ring(5, 5, 2.6, GOLD[3], 1.4)
    c.line(7, 7, 12, 12, GOLD[3], 2)
    c.dot(11, 9, GOLD[3]); c.dot(12, 10, GOLD[4])
    return _finish(c)
