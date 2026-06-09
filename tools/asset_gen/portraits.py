"""40x40 hero portraits (head + shoulders) for HUD / class select."""
from palette import (ARCANE, FIRE, GOLD, IRON, OUTLINE, UI_DARK, WOOD, hx,
                     lighter, darker, mix)
from characters import HEROES
from pets import PETS, EVOLVED_NAME
from pixel import Canvas


def portrait(spec):
    c = Canvas(40, 40)
    skin = spec['skin']
    m, sub, tr = spec['main'], spec['sub'], spec['trim']
    # backdrop wash
    c.vgrad(0, 0, 40, 40, mix(UI_DARK[2], m, 0.25), UI_DARK[1])
    # shoulders
    c.rect(6, 30, 28, 10, m)
    c.rect(6, 30, 28, 2, lighter(m, 0.2))
    c.rect(17, 30, 6, 10, sub)
    if spec.get('pauldrons'):
        c.rect(4, 29, 8, 6, IRON[3]); c.rect(28, 29, 8, 6, IRON[3])
        c.rect(4, 29, 8, 2, IRON[4]); c.rect(28, 29, 8, 2, IRON[4])
    # head
    c.round_rect(12, 12, 16, 17, skin[3])
    c.rect(13, 26, 14, 3, skin[2])
    # eyes + brows + mouth
    for ex in (16, 22):
        c.rect(ex, 19, 2, 2, OUTLINE)
        c.dot(ex, 19, hx('ffffff'))
        c.rect(ex - 1, 17, 4, 1, darker(skin[1], 0.8))
    c.rect(18, 25, 4, 1, skin[1])
    if spec.get('beard'):
        hair = spec.get('hair', WOOD[1])
        c.rect(13, 24, 14, 6, hair)
        c.rect(15, 24, 10, 1, skin[2])
        c.rect(18, 25, 4, 1, darker(hair, 0.7))
    # headgear
    hat = spec.get('hat')
    if hat == 'helm':
        c.rect(10, 8, 20, 7, IRON[2])
        c.rect(10, 13, 20, 2, IRON[3])
        c.rect(11, 8, 18, 2, IRON[4])
        c.rect(18, 2, 4, 6, m)
        c.rect(19, 1, 2, 2, lighter(m, 0.3))
    elif hat == 'mage':
        c.rect(8, 12, 24, 3, m)
        c.rect(8, 14, 24, 1, tr)
        for i, w in enumerate((16, 12, 8, 5, 3)):
            c.rect(12 + i * 3 - (i if i > 2 else 0), 9 - i * 2, w, 2, m)
        c.dot(26, 1, FIRE[4])
    elif hat == 'wizard':
        c.rect(6, 12, 28, 3, m)
        c.rect(12, 9, 16, 3, m)
        c.rect(14, 4, 11, 5, m)
        c.rect(16, 2, 7, 2, m)
        c.rect(12, 11, 16, 1, tr)
        c.dot(20, 3, ARCANE[5])
    elif hat == 'hood':
        c.rect(9, 7, 22, 8, m)
        c.rect(8, 12, 4, 16, m)
        c.rect(28, 12, 4, 16, m)
        c.rect(10, 7, 20, 2, lighter(m, 0.2))
        c.rect(12, 14, 16, 2, darker(m, 0.62))
    else:
        hair = spec.get('hair', WOOD[1])
        c.rect(11, 7, 18, 7, hair)
        c.rect(11, 12, 3, 8, hair); c.rect(26, 12, 3, 8, hair)
        if spec.get('long_hair'):
            c.rect(10, 12, 3, 18, hair); c.rect(27, 12, 3, 18, hair)
    c.bevel(0.12, 0.12)
    return c


def pet_portrait(pid, fn, evolved):
    c = Canvas(40, 40)
    c.vgrad(0, 0, 40, 40, UI_DARK[2], UI_DARK[1])
    spr = fn({'bob': 0}, evolved).scaled(2)
    c.paste(spr, (40 - spr.w) // 2, (40 - spr.h) // 2 + 2)
    return c


def gen(sheet):
    for cid, spec in HEROES.items():
        sheet.add_image('portrait/' + cid, portrait(spec))
    from npcs import NPCS
    for nid, spec in NPCS.items():
        sheet.add_image('portrait/' + nid, portrait(spec))
    for pid, fn in PETS.items():
        sheet.add_image('portrait/' + pid, pet_portrait(pid, fn, 0))
        sheet.add_image('portrait/' + EVOLVED_NAME[pid], pet_portrait(pid, fn, 1))
