"""16x16 ground/wall tiles for all biomes, town and dungeon themes.
Returns tile metadata (solidity, animation) merged into the manifest."""
from palette import (DARKLAND, DIRT, FOLIAGE, GRASS, MOUNTAIN, OUTLINE,
                     SAND, SNOW, STONE, SWAMP, SWAMP_WATER, WATER, darker, hx,
                     lighter, mix, with_a)
from pixel import Canvas, rng_for

T = 16


def _ground(name, base, fleck_dark, fleck_light, n_dark=10, n_light=6, extra=None):
    """4 variants of a speckled ground tile."""
    out = []
    for v in range(4):
        rng = rng_for(name + str(v))
        c = Canvas(T, T)
        c.rect(0, 0, T, T, base)
        c.sprinkle(rng, 0, 0, T, T, fleck_dark, n_dark)
        c.sprinkle(rng, 0, 0, T, T, fleck_light, n_light)
        if extra:
            extra(c, rng, v)
        out.append(c)
    return out


def _grass_extra(c, rng, v):
    for _ in range(3):
        x, y = rng.randrange(1, 15), rng.randrange(1, 14)
        c.dot(x, y, GRASS[3]); c.dot(x, y - 1, GRASS[3])


def _cobble(c, rng, v):
    for yy in range(0, T, 5):
        for xx in range(0, T, 5):
            ox = 2 if (yy // 5) % 2 else 0
            c.hollow_rect(xx + ox, yy, 5, 5, darker(STONE[3], 0.8))
            c.dot(xx + ox + 1, yy + 1, lighter(STONE[3], 0.18))


def _plank(c, rng, v):
    for yy in range(0, T, 4):
        c.rect(0, yy, T, 4, hx('6e4a32') if (yy // 4 + v) % 2 else hx('7a5538'))
        c.rect(0, yy + 3, T, 1, hx('4d3327'))
        c.dot(rng.randrange(T), yy + 1, hx('57402c'))


def _crack(c, rng, v):
    if v % 2:
        x = rng.randrange(3, 12)
        base = tuple(int(t_) for t_ in c.px[8, 8][:3]) + (255,)
        for i in range(4):
            c.dot(x + i, 4 + i * 2 + rng.randrange(2), darker(base, 0.62))


def _water_frames(name, deep, mid, light, foam):
    frames = []
    for f in range(4):
        rng = rng_for(name)
        c = Canvas(T, T)
        c.rect(0, 0, T, T, deep)
        for i in range(5):
            y = (i * 4 + f) % T
            x = rng.randrange(T)
            c.dot(x, y, mid); c.dot((x + 1) % T, y, mid)
        for i in range(3):
            y = (i * 6 + f * 2 + 3) % T
            x = rng.randrange(T)
            c.dot(x, y, light)
        if f % 2:
            c.dot(rng.randrange(T), rng.randrange(T), foam)
        frames.append(c)
    return frames


def _wall(theme_base, theme_dark, theme_light, crack=False):
    c = Canvas(T, T)
    # top cap (lighter) + face (brick rows)
    c.rect(0, 0, T, 5, theme_light)
    c.rect(0, 4, T, 1, darker(theme_light, 0.8))
    c.rect(0, 5, T, 11, theme_base)
    for yy in (8, 12):
        c.rect(0, yy, T, 1, theme_dark)
    for i, xx in enumerate((4, 9, 13, 2, 7, 12)):
        c.rect(xx, 5 + (0 if i < 3 else 4), 1, 3, theme_dark)
    if crack:
        for i, (x, y) in enumerate(((7, 5), (8, 6), (7, 7), (9, 8), (8, 9), (8, 10), (9, 11))):
            c.dot(x, y, OUTLINE)
        c.dot(8, 12, theme_dark)
    return c


DUNGEON_THEMES = {
    'cave': (hx('3a3548'), hx('262233'), hx('565070')),
    'tomb': (hx('5c4a38'), hx('3a2e22'), hx('80684c')),
    'keep': (hx('414458'), hx('2a2c3a'), hx('5c6078')),
    'citadel': (hx('312442'), hx('1e1630'), hx('4a3a60')),
}


def gen(sheet):
    meta = {}

    def tiles(name, frames, solid=False, fps=0):
        if len(frames) == 1 or fps:
            sheet.add_anim('tile/' + name, frames, fps=fps or 1, loop=fps > 0)
            meta[name] = {'solid': solid, 'frames': len(frames), 'fps': fps}
        else:
            for i, f in enumerate(frames):
                sheet.add_anim('tile/%s_%d' % (name, i), [f], fps=1, loop=False)
            meta[name] = {'solid': solid, 'variants': len(frames)}

    tiles('grass', _ground('grass', GRASS[2], GRASS[1], GRASS[3], 12, 5, _grass_extra))
    tiles('swamp', _ground('swamp', SWAMP[2], SWAMP[1], SWAMP[3], 14, 4))
    tiles('sand', _ground('sand', SAND[2], SAND[1], SAND[3], 9, 6))
    tiles('mountain', _ground('mountain', MOUNTAIN[1], MOUNTAIN[0], MOUNTAIN[2], 10, 5, _crack))
    tiles('snow', _ground('snow', SNOW[3], SNOW[2], SNOW[4], 7, 7))
    tiles('ruins', _ground('ruins', mix(STONE[3], FOLIAGE[3], 0.18), STONE[2],
                           mix(STONE[4], FOLIAGE[4], 0.25), 11, 5, _crack))
    tiles('dark', _ground('dark', DARKLAND[1], DARKLAND[0], DARKLAND[2], 12, 4, _crack))
    tiles('dirt', _ground('dirt', DIRT[2], DIRT[1], DIRT[3], 10, 5))
    tiles('cobble', _ground('cobble', STONE[3], STONE[2], STONE[4], 0, 0, _cobble))
    tiles('plank', _ground('plank', hx('6e4a32'), hx('4d3327'), hx('92653f'), 0, 0, _plank))

    tiles('water', _water_frames('water', WATER[1], WATER[2], WATER[3], WATER[4]),
          solid=True, fps=5)
    tiles('swampwater', _water_frames('swampwater', SWAMP_WATER[0], SWAMP_WATER[1],
                                      SWAMP_WATER[2], SWAMP_WATER[3]), solid=True, fps=4)

    for th, (base, dark, light) in DUNGEON_THEMES.items():
        floor_extra = _crack
        tiles(th + '_floor', _ground(th + '_floor', darker(base, 0.72),
                                     darker(dark, 0.8), darker(light, 0.78), 8, 4, floor_extra))
        tiles(th + '_wall', [_wall(base, dark, light)], solid=True)
        tiles(th + '_wall_crack', [_wall(base, dark, light, crack=True)], solid=True)
        v = Canvas(T, T); v.rect(0, 0, T, T, hx('0d0a14'))
        tiles(th + '_void', [v], solid=True)

    # stairs (shared, neutral stone)
    sd = Canvas(T, T)
    for i in range(4):
        sd.rect(2 + i, 2 + i * 3, 12 - i * 2, 3, [STONE[3], STONE[2], STONE[1], STONE[0]][i])
    sd.outline()
    tiles('stairs_down', [sd])
    su = Canvas(T, T)
    for i in range(4):
        su.rect(2 + i, 11 - i * 3, 12 - i * 2, 3, [STONE[1], STONE[2], STONE[3], STONE[4]][i])
    su.outline()
    tiles('stairs_up', [su])

    # decor overlay tiles (transparent bg)
    def decor(name, draw):
        c = Canvas(T, T); draw(c, rng_for(name)); tiles(name, [c])

    decor('flowers', lambda c, r: [
        (c.dot(x, y, col), c.dot(x, y + 1, GRASS[1]))
        for x, y, col in ((3, 5, hx('e87fb0')), (9, 3, hx('ffe88a')), (12, 9, hx('e6fbff')), (6, 11, hx('e87fb0')))])
    decor('tuft', lambda c, r: [
        (c.dot(x, y, GRASS[3]), c.dot(x, y - 1, GRASS[3]), c.dot(x + 1, y, GRASS[2]))
        for x, y in ((4, 6), (10, 10), (12, 4))])
    decor('reeds', lambda c, r: [
        (c.line(x, 13, x, y, SWAMP[3]), c.dot(x, y - 1, SWAMP[4]))
        for x, y in ((4, 6), (7, 4), (11, 7))])
    decor('pebbles', lambda c, r: [
        (c.dot(x, y, STONE[3]), c.dot(x + 1, y, STONE[2]))
        for x, y in ((4, 5), (10, 11), (12, 6), (6, 12))])
    decor('bones_decal', lambda c, r: (
        c.line(3, 12, 7, 10, hx('cfc6ad')), c.dot(3, 11, hx('ece5d0')),
        c.line(10, 5, 13, 6, hx('9c937e'))))
    decor('moss', lambda c, r: [
        c.dot(r.randrange(T), r.randrange(T), FOLIAGE[3] if i % 3 else FOLIAGE[4])
        for i in range(12)])
    decor('snowtuft', lambda c, r: [
        (c.dot(x, y, SNOW[4]), c.dot(x + 1, y, SNOW[3]))
        for x, y in ((4, 4), (11, 8), (7, 12))])
    decor('embers_decal', lambda c, r: [
        c.dot(r.randrange(T), r.randrange(T), hx('e04f2e') if i % 2 else hx('f5862e'))
        for i in range(5)])

    return meta
