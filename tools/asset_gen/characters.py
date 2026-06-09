"""Hero + humanoid sprite generator: 24x24 frames, 3 facings (down/side/up),
animations: idle(4) walk(6) attack(5) roll(4) hurt(2) death(5).
Side facing is drawn facing RIGHT; runtime flips for left."""
import math

from palette import (ARCANE, FIRE, FROST, GOLD, IRON, LEATHER, OUTLINE, POISON,
                     SHADOW, SKIN, SKIN_PALE, WOOD, MAGE_C, ROGUE_C, WARRIOR_C,
                     WIZARD_C, darker, lighter, with_a, hx, mix)
from pixel import Canvas

CW = CH = 24
GROUND = 21  # feet baseline


# ---------------------------------------------------------------- weapons --
def _sword(c, px, py, ang, cls):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    L = 7
    c.line(px + dx * 2, py + dy * 2, px + dx * L, py + dy * L, IRON[3])
    c.dot(px + dx * L, py + dy * L, IRON[4])
    c.line(px + dx * 2.4 - dy * 1.6, py + dy * 2.4 + dx * 1.6,
           px + dx * 2.4 + dy * 1.6, py + dy * 2.4 - dx * 1.6, GOLD[2])
    c.dot(px - dx, py - dy, WOOD[2])


def _staff_fire(c, px, py, ang, cls):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    c.line(px - dx * 3, py - dy * 3, px + dx * 6, py + dy * 6, WOOD[3])
    glow = cls.get('orb', 1)
    tipx, tipy = px + dx * 7, py + dy * 7
    if glow >= 2:
        c.disc(tipx, tipy, glow, with_a(FIRE[3], 120))
    c.disc(tipx, tipy, max(1, glow - 1), FIRE[4])
    c.dot(tipx, tipy, FIRE[5])


def _staff_arcane(c, px, py, ang, cls):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    c.line(px - dx * 3, py - dy * 3, px + dx * 6, py + dy * 6, WOOD[2])
    glow = cls.get('orb', 1)
    tipx, tipy = px + dx * 7, py + dy * 7
    c.dot(px + dx * 6 - dy, py + dy * 6 + dx, IRON[3])
    c.dot(px + dx * 6 + dy, py + dy * 6 - dx, IRON[3])
    if glow >= 2:
        c.disc(tipx, tipy, glow, with_a(ARCANE[4], 120))
    c.disc(tipx, tipy, max(1, glow - 1), ARCANE[4])
    c.dot(tipx, tipy, ARCANE[5])


def _daggers(c, px, py, ang, cls):
    a = math.radians(ang)
    dx, dy = math.cos(a), math.sin(a)
    c.line(px + dx, py + dy, px + dx * 4, py + dy * 4, IRON[3])
    c.dot(px + dx * 4, py + dy * 4, IRON[4])
    c.dot(px, py, LEATHER[2])


WEAPONS = {'sword': _sword, 'staff_fire': _staff_fire,
           'staff_arcane': _staff_arcane, 'daggers': _daggers}


# ------------------------------------------------------------- hats/hair --
def _draw_hat(c, spec, facing, hx0, hy0, hw):
    kind = spec.get('hat')
    skin = spec['skin']
    hair = spec.get('hair', WOOD[1])
    m = spec['main']; tr = spec['trim']
    if kind == 'helm':
        c.rect(hx0, hy0 - 1, hw, 3, IRON[2])
        c.rect(hx0, hy0 + 1, hw, 1, IRON[3])
        if facing == 'down':
            c.rect(hx0 + hw // 2, hy0 + 2, 1, 2, IRON[2])  # nose guard
        c.rect(hx0 + hw // 2 - 1, hy0 - 3, 2, 2, m)        # plume
    elif kind == 'mage':
        for i in range(4):
            ww = max(1, hw - 2 - i * 2)
            c.rect(hx0 + 1 + i + (1 if i >= 2 else 0), hy0 - 2 - i, ww, 1, m)
        c.rect(hx0 - 1, hy0 - 1, hw + 2, 1, m)
        c.rect(hx0 - 1, hy0, hw + 2, 1, tr)
        c.dot(hx0 + hw - 1, hy0 - 5, m)
    elif kind == 'wizard':
        c.rect(hx0 - 2, hy0 - 1, hw + 4, 1, m)
        c.rect(hx0 + 1, hy0 - 2, hw - 2, 1, m)
        c.rect(hx0 + 2, hy0 - 4, hw - 4, 2, m)
        c.rect(hx0 + 3, hy0 - 5, hw - 6, 1, m)
        c.rect(hx0 + 1, hy0 - 2, hw - 2, 1, tr)
    elif kind == 'hood':
        c.rect(hx0 - 1, hy0 - 2, hw + 2, 3, m)
        c.rect(hx0 - 1, hy0 + 1, 1, 4, m)
        c.rect(hx0 + hw, hy0 + 1, 1, 4, m)
        c.rect(hx0, hy0 - 1, hw, 1, lighter(m, 0.18))
    else:  # bare hair
        c.rect(hx0, hy0 - 2, hw, 2, hair)
        c.dot(hx0, hy0, hair); c.dot(hx0 + hw - 1, hy0, hair)
        if spec.get('long_hair') and facing != 'down':
            c.rect(hx0, hy0 + 1, 1, 4, hair)
            c.rect(hx0 + hw - 1, hy0 + 1, 1, 4, hair)
        if facing == 'up':
            c.rect(hx0, hy0 - 1, hw, 4, hair)


# ------------------------------------------------------------------ body --
def draw_humanoid(spec, facing, pose):
    """pose: bob, legs (-2..2 phase), arms, lean, weapon_ang/None, orb, thrust,
       special: 'roll'/'dead'/'kneel'/'lying'."""
    c = Canvas(CW, CH)
    cx = 12
    bob = pose.get('bob', 0)
    lean = pose.get('lean', 0)
    legs = pose.get('legs', 0)
    arms = pose.get('arms', 0)
    skin = spec['skin']
    m, sub, tr = spec['main'], spec['sub'], spec['trim']
    pants = spec.get('pants', LEATHER[1])
    boots = spec.get('boots', LEATHER[0])
    robe = spec.get('robe', False)

    sp = pose.get('special')
    if sp == 'roll':
        rot = pose.get('rot', 0)
        c.disc(cx, 16, 4.6, m)
        c.disc(cx, 16, 3.0, sub)
        a = math.radians(rot)
        c.disc(cx + math.cos(a) * 3, 16 + math.sin(a) * 3, 1.6, skin[3])
        c.bevel(); c.outline()
        return c
    if sp in ('kneel', 'lying'):
        if sp == 'kneel':
            c.rect(cx - 4, 12, 8, 6, m)
            c.rect(cx - 4, 15, 8, 1, tr)
            c.rect(cx - 3, 18, 2, 2, boots); c.rect(cx + 1, 18, 2, 2, boots)
            c.ellipse(cx, 9, 3.4, 3.2, skin[3])
            _draw_hat(c, spec, 'down', cx - 4, 7, 8)
            c.dot(cx - 2, 9, OUTLINE); c.dot(cx + 1, 9, OUTLINE)
        else:
            c.ellipse(cx, 18, 6.5, 2.6, m)
            c.ellipse(cx - 6, 17, 2.6, 2.4, skin[3])
            c.rect(cx + 4, 17, 3, 2, boots)
        c.bevel(); c.outline()
        return c

    by = 10 + bob  # body top
    if facing in ('down', 'up'):
        # legs / robe hem
        if robe:
            c.rect(cx - 4, by + 5, 8, 6 - bob, m)
            hem = pose.get('hem', 0)
            c.rect(cx - 4 - (1 if hem < 0 else 0), GROUND - 1, 9 + abs(hem), 1, darker(m))
            c.dot(cx - 2, GROUND, boots); c.dot(cx + 2, GROUND, boots)
        else:
            lf, rf = (legs, -legs) if legs else (0, 0)
            c.rect(cx - 3, by + 6, 2, 5 - max(0, lf), pants)
            c.rect(cx + 1, by + 6, 2, 5 - max(0, rf), pants)
            c.rect(cx - 3, GROUND - 1 - max(0, lf), 2, 2, boots)
            c.rect(cx + 1, GROUND - 1 - max(0, rf), 2, 2, boots)
        # torso
        c.rect(cx - 4 + lean, by, 8, 6, m)
        c.rect(cx - 4 + lean, by + 4, 8, 1, tr)              # belt
        c.rect(cx - 1 + lean, by, 2, 4, sub)                  # tabard stripe
        if spec.get('pauldrons'):
            c.rect(cx - 5 + lean, by, 2, 2, IRON[3])
            c.rect(cx + 3 + lean, by, 2, 2, IRON[3])
        # arms
        c.rect(cx - 5 + lean, by + 1 + arms, 1, 4, m)
        c.rect(cx + 4 + lean, by + 1 - arms, 1, 4, m)
        c.dot(cx - 5 + lean, by + 5 + arms, skin[3])
        c.dot(cx + 4 + lean, by + 5 - arms, skin[3])
        # head
        hy = by - 7
        c.round_rect(cx - 4 + lean, hy + 1, 8, 6, skin[3])
        c.rect(cx - 3 + lean, hy + 6, 6, 1, skin[2])
        if facing == 'down':
            c.dot(cx - 2 + lean, hy + 4, OUTLINE)
            c.dot(cx + 1 + lean, hy + 4, OUTLINE)
            if spec.get('beard'):
                c.rect(cx - 2 + lean, hy + 6, 4, 2, spec.get('hair', WOOD[1]))
        _draw_hat(c, spec, facing, cx - 4 + lean, hy + 1, 8)
        if facing == 'up' and spec.get('hat') == 'hood':
            c.rect(cx - 4 + lean, hy + 1, 8, 6, m)
            c.rect(cx - 4 + lean, hy + 1, 8, 1, lighter(m, 0.18))
        wa = pose.get('weapon_ang')
        if wa is not None and spec.get('weapon'):
            px, py = (cx + 3, by + 5) if facing == 'down' else (cx - 4, by + 3)
            spec2 = dict(spec); spec2['orb'] = pose.get('orb', 1)
            WEAPONS[spec['weapon']](c, px + pose.get('thrust', 0) * (0), py, wa, spec2)
    else:  # side, facing right
        th = pose.get('thrust', 0)
        if robe:
            c.rect(cx - 3, by + 5, 6, 6 - bob, m)
            c.dot(cx + 1 + (legs > 0), GROUND, boots)
            c.dot(cx - 2 - (legs < 0), GROUND, boots)
        else:
            fl = legs   # front leg stride
            c.rect(cx - 1 + fl, by + 6, 2, 5, pants)
            c.rect(cx - 1 - fl, by + 7, 2, 4, pants)
            c.rect(cx - 1 + fl, GROUND - 1, 3, 2, boots)
            c.rect(cx - 2 - fl, GROUND - 1, 2, 2, boots)
        c.rect(cx - 3 + lean, by, 6, 6, m)
        c.rect(cx - 3 + lean, by + 4, 6, 1, tr)
        if spec.get('pauldrons'):
            c.rect(cx - 3 + lean, by, 3, 2, IRON[3])
        # back arm hidden; front arm
        c.rect(cx + 1 + lean + th, by + 1, 1, 4, m)
        c.dot(cx + 1 + lean + th, by + 5, skin[3])
        hy = by - 7
        c.round_rect(cx - 3 + lean, hy + 1, 7, 6, skin[3])
        c.rect(cx - 2 + lean, hy + 6, 5, 1, skin[2])
        c.dot(cx + 2 + lean, hy + 4, OUTLINE)            # eye
        c.dot(cx + 4 + lean, hy + 5, skin[2])            # nose
        _draw_hat(c, spec, facing, cx - 3 + lean, hy + 1, 7)
        wa = pose.get('weapon_ang')
        if wa is not None and spec.get('weapon'):
            spec2 = dict(spec); spec2['orb'] = pose.get('orb', 1)
            WEAPONS[spec['weapon']](c, cx + 2 + lean + th, by + 4, wa, spec2)
    c.bevel()
    c.outline()
    return c


# -------------------------------------------------------------- anim sets --
IDLE_ANGLES = {'down': 35, 'side': 25, 'up': 215}
ATTACK_SWEEP = {'down': [150, 115, 80, 45, 25],
                'side': [-65, -25, 10, 40, 60],
                'up': [205, 240, 275, 310, 335]}
CAST_ANGLES = {'down': [60, 55, 50, 50, 55], 'side': [-30, -38, -45, -45, -38],
               'up': [250, 255, 260, 260, 255]}


def hero_frames(spec, facing):
    """Returns dict anim_name -> [Canvas]."""
    out = {}
    ia = IDLE_ANGLES[facing]
    caster = spec.get('caster', False)
    out['idle'] = [draw_humanoid(spec, facing,
                   {'bob': [0, 0, 1, 0][i], 'weapon_ang': ia, 'hem': 0}) for i in range(4)]
    out['walk'] = []
    for i in range(6):
        ph = [0, 1, 0, 0, -1, 0][i]
        bob = [0, 1, 0, 0, 1, 0][i]
        out['walk'].append(draw_humanoid(spec, facing,
            {'bob': bob, 'legs': ph, 'arms': ph, 'weapon_ang': ia, 'hem': ph}))
    out['attack'] = []
    sweep = CAST_ANGLES[facing] if caster else ATTACK_SWEEP[facing]
    for i in range(5):
        pose = {'weapon_ang': sweep[i], 'lean': [0, 0, 1, 1, 0][i] if facing == 'side' else 0,
                'orb': [1, 2, 3, 3, 2][i] if caster else 1,
                'thrust': [0, 1, 2, 1, 0][i] if spec.get('weapon') == 'daggers' else 0}
        out['attack'].append(draw_humanoid(spec, facing, pose))
    out['roll'] = [draw_humanoid(spec, facing, {'special': 'roll', 'rot': i * 90})
                   for i in range(4)]
    out['hurt'] = [draw_humanoid(spec, facing, {'lean': -1, 'weapon_ang': ia}),
                   draw_humanoid(spec, facing, {'lean': -1, 'bob': 1, 'weapon_ang': ia})]
    out['death'] = [draw_humanoid(spec, facing, {'lean': -1, 'weapon_ang': ia}),
                    draw_humanoid(spec, facing, {'special': 'kneel'}),
                    draw_humanoid(spec, facing, {'special': 'kneel', 'bob': 1}),
                    draw_humanoid(spec, facing, {'special': 'lying'}),
                    draw_humanoid(spec, facing, {'special': 'lying'})]
    return out


HEROES = {
    'warrior': {'skin': SKIN, 'main': WARRIOR_C['main'], 'sub': WARRIOR_C['sub'],
                'trim': WARRIOR_C['trim'], 'hat': 'helm', 'weapon': 'sword',
                'pauldrons': True, 'pants': LEATHER[1], 'boots': IRON[1]},
    'mage': {'skin': SKIN_PALE, 'main': MAGE_C['main'], 'sub': MAGE_C['sub'],
             'trim': MAGE_C['trim'], 'hat': 'mage', 'weapon': 'staff_fire',
             'robe': True, 'caster': True},
    'wizard': {'skin': SKIN, 'main': WIZARD_C['main'], 'sub': WIZARD_C['sub'],
               'trim': WIZARD_C['trim'], 'hat': 'wizard', 'weapon': 'staff_arcane',
               'robe': True, 'caster': True, 'beard': True, 'hair': hx('cfcfdb')},
    'rogue': {'skin': SKIN, 'main': ROGUE_C['main'], 'sub': ROGUE_C['sub'],
              'trim': ROGUE_C['trim'], 'hat': 'hood', 'weapon': 'daggers',
              'pants': hx('22322a'), 'boots': LEATHER[0]},
}

FPS = {'idle': 5, 'walk': 11, 'attack': 14, 'roll': 14, 'hurt': 10, 'death': 8}
LOOP = {'idle': True, 'walk': True, 'attack': False, 'roll': False,
        'hurt': False, 'death': False}


def gen(sheet):
    for cid, spec in HEROES.items():
        for facing in ('down', 'side', 'up'):
            frames = hero_frames(spec, facing)
            for anim, fl in frames.items():
                sheet.add_anim('%s/%s_%s' % (cid, anim, facing), fl,
                               fps=FPS[anim], loop=LOOP[anim])
