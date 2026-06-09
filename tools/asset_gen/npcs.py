"""Town NPC sprites, reusing the hero humanoid renderer (no weapons)."""
from palette import (FOLIAGE, GOLD, IRON, LEATHER, SKIN, SKIN_PALE, WOOD, hx)
from characters import draw_humanoid

NPCS = {
    'elder': {'skin': SKIN_PALE, 'main': hx('2a6058'), 'sub': hx('3f8a7e'),
              'trim': GOLD[3], 'robe': True, 'beard': True, 'hair': hx('e8e8e8')},
    'blacksmith': {'skin': SKIN, 'main': hx('6e4a32'), 'sub': hx('4d3327'),
                   'trim': IRON[3], 'hair': hx('2e1f1a'), 'beard': True,
                   'pants': LEATHER[1], 'boots': LEATHER[0]},
    'alchemist': {'skin': SKIN_PALE, 'main': hx('3f6e2a'), 'sub': hx('5c9440'),
                  'trim': hx('b5e84a'), 'robe': True, 'hair': hx('b8542a')},
    'petkeeper': {'skin': SKIN, 'main': hx('a85a78'), 'sub': hx('cc7d9a'),
                  'trim': hx('ffe88a'), 'robe': True, 'hair': hx('f5c542'),
                  'long_hair': True},
    'innkeeper': {'skin': SKIN, 'main': hx('7a5538'), 'sub': hx('9c7148'),
                  'trim': hx('e8cf96'), 'hair': hx('4d3327'),
                  'pants': hx('3a3548'), 'boots': LEATHER[0]},
    'captain': {'skin': SKIN, 'main': hx('33508a'), 'sub': hx('4a6cb0'),
                'trim': GOLD[3], 'hat': 'helm', 'pauldrons': True,
                'pants': IRON[1], 'boots': IRON[0]},
    'villager_m': {'skin': SKIN, 'main': hx('8a7444'), 'sub': hx('a89058'),
                   'trim': LEATHER[2], 'hair': hx('6e4a32'),
                   'pants': hx('57402c'), 'boots': LEATHER[1]},
    'villager_f': {'skin': SKIN_PALE, 'main': hx('7a4458'), 'sub': hx('9a5c74'),
                   'trim': hx('e8cf96'), 'robe': True, 'hair': hx('2e1f1a'),
                   'long_hair': True},
}


def gen(sheet):
    for nid, spec in NPCS.items():
        for facing in ('down', 'side', 'up'):
            idle = [draw_humanoid(spec, facing, {'bob': [0, 0, 1, 0][i]})
                    for i in range(4)]
            walk = [draw_humanoid(spec, facing,
                    {'bob': [0, 1, 0, 0, 1, 0][i], 'legs': [0, 1, 0, 0, -1, 0][i],
                     'arms': [0, 1, 0, 0, -1, 0][i], 'hem': [0, 1, 0, 0, -1, 0][i]})
                    for i in range(6)]
            sheet.add_anim('%s/idle_%s' % (nid, facing), idle, fps=4, loop=True)
            sheet.add_anim('%s/walk_%s' % (nid, facing), walk, fps=9, loop=True)
