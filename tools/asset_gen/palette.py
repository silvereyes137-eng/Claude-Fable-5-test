"""Master palette for Emberveil. Every asset samples only these ramps,
which is what keeps the whole game visually consistent."""


def hx(s, a=255):
    s = s.lstrip('#')
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)


# ---- core neutrals -------------------------------------------------------
OUTLINE = hx('1a1424')          # universal dark plum outline
DEEP = hx('0d0a14')
WHITE = hx('ffffff')

STONE = [hx('2b2837'), hx('3e3a4d'), hx('5c5870'), hx('807d94'), hx('a6a5b8'), hx('cfcfdb')]
BONE = [hx('6e6657'), hx('9c937e'), hx('cfc6ad'), hx('ece5d0'), hx('fbf7ea')]
IRON = [hx('33394a'), hx('4d5670'), hx('707d9c'), hx('9aa8c4'), hx('ccd6e8')]
GOLD = [hx('6e4312'), hx('a86a16'), hx('d99a2b'), hx('f5c542'), hx('ffe88a')]
WOOD = [hx('2e1f1a'), hx('4d3327'), hx('6e4a32'), hx('92653f'), hx('b8854f'), hx('d9a868')]
LEATHER = [hx('3a2820'), hx('593c2a'), hx('7a5538'), hx('9c7148')]

SKIN = [hx('7a4632'), hx('a86248'), hx('cf8a62'), hx('eab184'), hx('f7d3a8')]
SKIN_PALE = [hx('8a5a50'), hx('b87f6e'), hx('dba892'), hx('f2cdb2')]
GREEN_SKIN = [hx('1f3d22'), hx('33592c'), hx('4f7d3a'), hx('72a34e'), hx('9cc46a')]

# ---- nature --------------------------------------------------------------
FOLIAGE = [hx('16301f'), hx('1f4a2c'), hx('2f6e38'), hx('4a9c44'), hx('76c454'), hx('b3e077')]
GRASS = [hx('2c5a33'), hx('38703c'), hx('478a44'), hx('58a04c')]
SWAMP = [hx('232e18'), hx('36471f'), hx('4c6128'), hx('667c34'), hx('8a9c48')]
SWAMP_WATER = [hx('1d2e1e'), hx('2a4430'), hx('3a5c3e'), hx('567a52')]
SAND = [hx('8a6238'), hx('b08a4c'), hx('cfa861'), hx('e8c87e'), hx('f7e0a4')]
DESERT_ROCK = [hx('5c3a2a'), hx('80543a'), hx('a4724c'), hx('c49464')]
SNOW = [hx('8093b8'), hx('a8b8d4'), hx('cdd9ea'), hx('e8eff8'), hx('ffffff')]
ICE = [hx('3a6a94'), hx('5694c2'), hx('84c2e0'), hx('bfe6f2'), hx('e6fbff')]
MOUNTAIN = [hx('3a3548'), hx('524c63'), hx('6f6a82'), hx('928fa6'), hx('b8b6c8')]
DARKLAND = [hx('1c1526'), hx('2c2138'), hx('3e2f4d'), hx('554263'), hx('6f5880')]
WATER = [hx('11303e'), hx('1a4e5e'), hx('287d86'), hx('3fb3b0'), hx('7fe0d0')]
DIRT = [hx('3d2c20'), hx('57402c'), hx('73563a'), hx('8f6f4a'), hx('ab8a5e')]

# ---- magic schools -------------------------------------------------------
FIRE = [hx('5c1626'), hx('a8232c'), hx('e04f2e'), hx('f5862e'), hx('ffc54d'), hx('fff3a6')]
FROST = [hx('1b3a66'), hx('2a6396'), hx('3f9cc4'), hx('7fd0e8'), hx('ccf2ff')]
ARCANE = [hx('241638'), hx('3c2260'), hx('5c359c'), hx('8a55d6'), hx('bd8af0'), hx('e8d4ff')]
POISON = [hx('1d3310'), hx('2e4d14'), hx('4f7d1d'), hx('7fb32a'), hx('b5e84a'), hx('e2ff8a')]
SHADOW = [hx('150f22'), hx('251a3d'), hx('3a2a5e'), hx('5b4488'), hx('8268b3'), hx('b09ad9')]
HOLY = [hx('8a7424'), hx('c2a832'), hx('ecd25c'), hx('fff0a0'), hx('fffbe0')]
BLOOD = [hx('4a0e1c'), hx('7a1626'), hx('aa2533'), hx('d6404a')]

# ---- class colorways -----------------------------------------------------
WARRIOR_C = {'main': hx('8c2230'), 'sub': hx('c03434'), 'trim': GOLD[3], 'metal': IRON}
MAGE_C = {'main': hx('a8392a'), 'sub': hx('e0622e'), 'trim': GOLD[4], 'metal': IRON}
WIZARD_C = {'main': hx('2c3f8a'), 'sub': hx('4a63c4'), 'trim': ARCANE[4], 'metal': IRON}
ROGUE_C = {'main': hx('2e4438'), 'sub': hx('486850'), 'trim': hx('9aa8c4'), 'metal': IRON}

RARITY = {
    'common': hx('c8c8c8'),
    'uncommon': hx('5fd35f'),
    'rare': hx('5a9ae0'),
    'epic': hx('b06ae8'),
    'legendary': hx('ffa53d'),
}

UI_PAPER = [hx('4a3526'), hx('8a6a44'), hx('c9a86a'), hx('e8cf96'), hx('f5e6bd')]
UI_DARK = [hx('14101e'), hx('201a2e'), hx('2c2440'), hx('3a3052'), hx('4c4066')]
HP_COL = [hx('7a1626'), hx('c03434'), hx('e85d4a')]
MP_COL = [hx('1b2a52'), hx('3a6ab0'), hx('5a9ae0')]
XP_COL = [hx('8a6a10'), hx('d99a2b'), hx('ffe88a')]


def darker(c, f=0.7):
    return (int(c[0] * f), int(c[1] * f), int(c[2] * f), c[3])


def lighter(c, f=0.35):
    return (min(255, int(c[0] + (255 - c[0]) * f)),
            min(255, int(c[1] + (255 - c[1]) * f)),
            min(255, int(c[2] + (255 - c[2]) * f)), c[3])


def with_a(c, a):
    return (c[0], c[1], c[2], a)


def mix(a, b, t):
    return (int(a[0] + (b[0] - a[0]) * t), int(a[1] + (b[1] - a[1]) * t),
            int(a[2] + (b[2] - a[2]) * t), int(a[3] + (b[3] - a[3]) * t))
