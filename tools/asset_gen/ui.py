"""UI art: 9-patch panels/buttons, bars, joystick, action rings, frames,
small glyphs. Manifest 'ui' entries carry nine-patch margins."""
import math

from palette import (ARCANE, GOLD, HP_COL, IRON, LEATHER, MP_COL, OUTLINE,
                     RARITY, STONE, UI_DARK, UI_PAPER, WHITE, WOOD, XP_COL,
                     darker, hx, lighter, mix, with_a)
from pixel import Canvas


def _panel_paper():
    c = Canvas(24, 24)
    c.rect(1, 1, 22, 22, UI_PAPER[3])
    c.rect(2, 2, 20, 2, UI_PAPER[4])
    c.rect(2, 20, 20, 2, UI_PAPER[2])
    c.hollow_rect(1, 1, 22, 22, UI_PAPER[1])
    c.hollow_rect(0, 0, 24, 24, UI_PAPER[0])
    for x, y in ((2, 2), (20, 2), (2, 20), (20, 20)):
        c.rect(x, y, 2, 2, GOLD[2]); c.dot(x, y, GOLD[3])
    return c


def _panel_dark():
    c = Canvas(24, 24)
    c.rect(1, 1, 22, 22, UI_DARK[1])
    c.rect(2, 2, 20, 2, UI_DARK[2])
    c.hollow_rect(1, 1, 22, 22, UI_DARK[3])
    c.hollow_rect(0, 0, 24, 24, OUTLINE)
    for x, y in ((1, 1), (21, 1), (1, 21), (21, 21)):
        c.rect(x, y, 2, 2, GOLD[2])
    return c


def _tooltip():
    c = Canvas(16, 16)
    c.rect(1, 1, 14, 14, with_a(UI_DARK[0], 235))
    c.hollow_rect(0, 0, 16, 16, UI_DARK[4])
    return c


def _inset():
    c = Canvas(16, 16)
    c.rect(1, 1, 14, 14, UI_DARK[0])
    c.rect(1, 1, 14, 2, darker(UI_DARK[0], 0.6))
    c.hollow_rect(0, 0, 16, 16, UI_DARK[3])
    return c


def _button(state):
    c = Canvas(24, 24)
    if state == 'normal':
        base, top, bot = LEATHER[2], LEATHER[3], LEATHER[1]
    elif state == 'pressed':
        base, top, bot = LEATHER[1], LEATHER[1], LEATHER[2]
    elif state == 'hover':
        base, top, bot = lighter(LEATHER[2], 0.12), lighter(LEATHER[3], 0.12), LEATHER[1]
    else:  # disabled
        base, top, bot = STONE[1], STONE[2], STONE[0]
    c.rect(1, 1, 22, 22, base)
    c.rect(2, 2, 20, 3, top)
    c.rect(2, 19, 20, 3, bot)
    c.hollow_rect(1, 1, 22, 22, darker(base, 0.55))
    c.hollow_rect(0, 0, 24, 24, OUTLINE)
    if state != 'disabled':
        c.dot(2, 2, GOLD[3]); c.dot(21, 2, GOLD[3])
    return c


def _tab(active):
    c = Canvas(20, 20)
    base = UI_PAPER[3] if active else UI_DARK[2]
    c.rect(1, 2, 18, 18, base)
    c.rect(2, 2, 16, 2, lighter(base, 0.15))
    c.hollow_rect(0, 1, 20, 19, OUTLINE)
    if active:
        c.rect(2, 18, 16, 2, base)
    return c


def _slot():
    c = Canvas(22, 22)
    c.rect(1, 1, 20, 20, UI_DARK[1])
    c.rect(1, 1, 20, 2, darker(UI_DARK[1], 0.6))
    c.hollow_rect(1, 1, 20, 20, UI_DARK[3])
    c.hollow_rect(0, 0, 22, 22, OUTLINE)
    return c


def _rarity_frame(col):
    c = Canvas(22, 22)
    c.hollow_rect(0, 0, 22, 22, darker(col, 0.55))
    c.hollow_rect(1, 1, 20, 20, col)
    for x, y in ((0, 0), (19, 0), (0, 19), (19, 19)):
        c.rect(x + 1, y + 1, 2, 2, lighter(col, 0.4))
    return c


def _bar_frame():
    c = Canvas(16, 14)
    c.rect(1, 1, 14, 12, UI_DARK[0])
    c.hollow_rect(0, 0, 16, 14, UI_DARK[4])
    c.hollow_rect(1, 1, 14, 12, OUTLINE)
    return c


def _bar_fill(cols):
    c = Canvas(8, 8)
    c.rect(0, 0, 8, 8, cols[1])
    c.rect(0, 0, 8, 2, cols[2])
    c.rect(0, 6, 8, 2, cols[0])
    return c


def _joy_base():
    s = 96
    c = Canvas(s, s)
    for y in range(s):
        for x in range(s):
            d = math.hypot(x - s / 2 + 0.5, y - s / 2 + 0.5)
            if d < s / 2 - 2:
                c.px[y, x] = with_a(UI_DARK[1], 90)
            if abs(d - (s / 2 - 3)) < 1.6:
                c.px[y, x] = with_a(STONE[4], 150)
            if abs(d - (s / 2 - 8)) < 0.9:
                c.px[y, x] = with_a(STONE[3], 70)
    for ang in range(4):
        a = math.radians(ang * 90)
        x, y = s / 2 + math.cos(a) * (s / 2 - 14), s / 2 + math.sin(a) * (s / 2 - 14)
        c.line(x - math.cos(a) * 4, y - math.sin(a) * 4, x, y, with_a(WHITE, 120))
    return c


def _joy_knob():
    s = 40
    c = Canvas(s, s)
    for y in range(s):
        for x in range(s):
            d = math.hypot(x - s / 2 + 0.5, y - s / 2 + 0.5)
            if d < s / 2 - 2:
                t = max(0.0, 1 - d / (s / 2))
                c.px[y, x] = with_a(mix(STONE[2], STONE[4], t), 200)
            if abs(d - (s / 2 - 2.5)) < 1.4:
                c.px[y, x] = with_a(GOLD[3], 220)
    return c


def _action_ring(size, base_col, pressed=False):
    c = Canvas(size, size)
    r = size / 2
    for y in range(size):
        for x in range(size):
            d = math.hypot(x - r + 0.5, y - r + 0.5)
            if d < r - 2:
                t = max(0.0, 1 - d / r)
                col = darker(base_col, 0.6) if pressed else base_col
                c.px[y, x] = with_a(mix(col, lighter(col, 0.3), t), 215)
            if abs(d - (r - 2.4)) < 1.5:
                c.px[y, x] = GOLD[2] if pressed else GOLD[3]
            elif abs(d - (r - 4.5)) < 0.8:
                c.px[y, x] = with_a(OUTLINE, 160)
    return c


def _radial_white(size):
    c = Canvas(size, size)
    r = size / 2
    for y in range(size):
        for x in range(size):
            if math.hypot(x - r + 0.5, y - r + 0.5) < r - 3:
                c.px[y, x] = (255, 255, 255, 255)
    return c


def _portrait_frame():
    c = Canvas(48, 48)
    c.hollow_rect(0, 0, 48, 48, OUTLINE)
    c.hollow_rect(1, 1, 46, 46, GOLD[2])
    c.hollow_rect(2, 2, 44, 44, GOLD[3])
    c.hollow_rect(3, 3, 42, 42, UI_DARK[3])
    c.rect(4, 4, 40, 40, UI_DARK[1])
    for x, y in ((0, 0), (44, 0), (0, 44), (44, 44)):
        c.rect(x + 1, y + 1, 3, 3, GOLD[3]); c.dot(x + 1, y + 1, GOLD[4])
    return c


def _minimap_frame():
    c = Canvas(40, 40)
    c.hollow_rect(0, 0, 40, 40, OUTLINE)
    c.hollow_rect(1, 1, 38, 38, GOLD[2])
    c.hollow_rect(2, 2, 36, 36, UI_DARK[3])
    c.rect(17, 0, 6, 3, GOLD[3])  # N tick
    return c


# ----------------------------------------------------------------- glyphs --
def _glyph(name):
    c = Canvas(12, 12)
    g = GOLD[3]; w = WHITE
    if name == 'heart':
        c.disc(4, 4, 2.2, HP_COL[1]); c.disc(8, 4, 2.2, HP_COL[1])
        for i in range(5):
            c.rect(2 + i, 5 + i, 9 - i * 2, 1, HP_COL[1])
        c.dot(3, 3, HP_COL[2])
    elif name == 'drop':
        for i in range(7):
            ww = min(7, 1 + i)
            c.rect(6 - ww // 2, 2 + i, ww, 1, MP_COL[1])
        c.disc(6, 8, 3, MP_COL[1]); c.dot(5, 7, MP_COL[2])
    elif name == 'coin':
        c.disc(6, 6, 4, GOLD[2]); c.disc(6, 6, 2.8, GOLD[3]); c.dot(5, 5, GOLD[4])
    elif name == 'bag':
        c.disc(6, 7, 4, LEATHER[2]); c.rect(4, 2, 4, 2, LEATHER[1]); c.dot(6, 7, GOLD[3])
    elif name == 'sword':
        c.line(2, 9, 8, 3, IRON[3]); c.dot(9, 2, IRON[4])
        c.line(7, 8, 9, 10, WOOD[2]); c.line(6, 6, 9, 9, GOLD[2])
    elif name == 'shield':
        c.rect(3, 2, 6, 5, IRON[3])
        for i in range(3):
            c.rect(3 + i, 7 + i, 6 - i * 2, 1, IRON[3])
        c.rect(3, 2, 6, 1, IRON[4]); c.dot(6, 5, GOLD[3])
    elif name == 'book':
        c.rect(2, 3, 8, 7, hx('8c2230')); c.rect(2, 3, 8, 1, hx('c03434'))
        c.rect(5, 3, 1, 7, GOLD[2]); c.dot(8, 5, GOLD[3])
    elif name == 'paw':
        c.disc(6, 8, 2.4, LEATHER[3])
        for x, y in ((3, 4), (6, 3), (9, 4)):
            c.disc(x, y, 1.2, LEATHER[3])
    elif name == 'map':
        c.rect(2, 3, 8, 7, UI_PAPER[3]); c.hollow_rect(2, 3, 8, 7, UI_PAPER[1])
        c.line(3, 8, 6, 5, HP_COL[1]); c.dot(8, 4, HP_COL[1])
    elif name == 'gear':
        c.ring(6, 6, 3.4, STONE[4], 1.6)
        for i in range(8):
            a = i * 0.785
            c.dot(6 + math.cos(a) * 5, 6 + math.sin(a) * 5, STONE[4])
        c.dot(6, 6, STONE[2])
    elif name == 'x':
        c.line(3, 3, 9, 9, HP_COL[1], 2); c.line(9, 3, 3, 9, HP_COL[1], 2)
    elif name == 'check':
        c.line(2, 6, 5, 9, hx('5fd35f'), 2); c.line(5, 9, 10, 3, hx('5fd35f'), 2)
    elif name == 'plus':
        c.rect(5, 2, 2, 8, hx('5fd35f')); c.rect(2, 5, 8, 2, hx('5fd35f'))
    elif name == 'arrow_r':
        for i in range(5):
            c.rect(3 + i, 2 + i, 1, 9 - i * 2, w)
    elif name == 'arrow_d':
        for i in range(5):
            c.rect(2 + i, 3 + i, 9 - i * 2, 1, w)
    elif name == 'lock':
        c.rect(3, 6, 6, 5, GOLD[2]); c.ring(6, 4, 2, GOLD[3], 1.2); c.dot(6, 8, OUTLINE)
    elif name == 'key':
        c.ring(4, 4, 2, GOLD[3], 1.3); c.line(6, 6, 10, 10, GOLD[3])
        c.dot(9, 8, GOLD[3]); c.dot(10, 9, GOLD[4])
    elif name == 'skull':
        c.disc(6, 5, 3.4, hx('ece5d0')); c.rect(4, 7, 5, 3, hx('ece5d0'))
        c.dot(5, 5, OUTLINE); c.dot(8, 5, OUTLINE); c.dot(6, 9, OUTLINE); c.dot(8, 9, OUTLINE)
    elif name == 'quest':
        c.rect(5, 2, 2, 5, GOLD[4]); c.rect(5, 9, 2, 2, GOLD[4])
    elif name == 'quest_done':
        c.rect(5, 2, 2, 5, hx('5fd35f')); c.rect(5, 9, 2, 2, hx('5fd35f'))
    elif name == 'star':
        c.line(2, 6, 10, 6, g); c.line(6, 2, 6, 10, g)
        c.line(3, 3, 9, 9, g); c.line(9, 3, 3, 9, g); c.dot(6, 6, GOLD[4])
    elif name == 'music':
        c.rect(7, 2, 1, 7, w); c.disc(6, 9, 1.6, w); c.rect(7, 2, 3, 2, w)
    elif name == 'sound':
        c.rect(2, 4, 3, 4, w)
        for i in range(3):
            c.rect(5 + i, 3 - i + 3, 1, 2 + i * 2 - 3 + 3, w)
        c.ring(8, 6, 3, with_a(w, 180), 1.0)
    elif name == 'pause':
        c.rect(3, 2, 2, 8, w); c.rect(7, 2, 2, 8, w)
    elif name == 'pet_chip':
        c.disc(6, 6, 4.4, with_a(UI_DARK[2], 220)); c.ring(6, 6, 4.6, GOLD[2], 1.0)
    elif name == 'speech':
        c.rect(2, 2, 8, 6, WHITE); c.line(4, 8, 4, 10, WHITE); c.dot(5, 8, WHITE)
    return c


GLYPHS = ('heart', 'drop', 'coin', 'bag', 'sword', 'shield', 'book', 'paw',
          'map', 'gear', 'x', 'check', 'plus', 'arrow_r', 'arrow_d', 'lock',
          'key', 'skull', 'quest', 'quest_done', 'star', 'music', 'sound',
          'pause', 'pet_chip', 'speech')


def gen(sheet, manifest):
    nine = {
        'panel_paper': (_panel_paper(), 8),
        'panel_dark': (_panel_dark(), 8),
        'tooltip': (_tooltip(), 5),
        'inset': (_inset(), 5),
        'btn_normal': (_button('normal'), 8),
        'btn_pressed': (_button('pressed'), 8),
        'btn_hover': (_button('hover'), 8),
        'btn_disabled': (_button('disabled'), 8),
        'tab_active': (_tab(True), 7),
        'tab_idle': (_tab(False), 7),
        'slot': (_slot(), 7),
        'bar_frame': (_bar_frame(), 5),
    }
    for nm, (cv, margin) in nine.items():
        sheet.add_image('ui/' + nm, cv)
        manifest['ui'][nm] = {'margin': margin}
    for tier, col in RARITY.items():
        sheet.add_image('ui/rarity_' + tier, _rarity_frame(col))
        manifest['ui']['rarity_' + tier] = {'margin': 7}

    sheet.add_image('ui/fill_hp', _bar_fill(HP_COL))
    sheet.add_image('ui/fill_mp', _bar_fill(MP_COL))
    sheet.add_image('ui/fill_xp', _bar_fill(XP_COL))
    sheet.add_image('ui/fill_boss', _bar_fill([hx('4a0e1c'), hx('aa2533'), hx('d6404a')]))
    sheet.add_image('ui/fill_pet', _bar_fill([hx('2a4d2a'), hx('4f7d3a'), hx('72a34e')]))

    sheet.add_image('ui/joy_base', _joy_base())
    sheet.add_image('ui/joy_knob', _joy_knob())
    sheet.add_image('ui/ring_big', _action_ring(64, UI_DARK[2]))
    sheet.add_image('ui/ring_big_pressed', _action_ring(64, UI_DARK[2], True))
    sheet.add_image('ui/ring_small', _action_ring(48, UI_DARK[2]))
    sheet.add_image('ui/ring_small_pressed', _action_ring(48, UI_DARK[2], True))
    sheet.add_image('ui/ring_dodge', _action_ring(52, hx('2a4d3a')))
    sheet.add_image('ui/ring_dodge_pressed', _action_ring(52, hx('2a4d3a'), True))
    sheet.add_image('ui/radial56', _radial_white(56))
    sheet.add_image('ui/portrait_frame', _portrait_frame())
    sheet.add_image('ui/minimap_frame', _minimap_frame())
    manifest['ui']['minimap_frame'] = {'margin': 6}

    for gname in GLYPHS:
        sheet.add_image('ui/g_' + gname, _glyph(gname))
