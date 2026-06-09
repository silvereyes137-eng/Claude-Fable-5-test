"""Generates every asset for Emberveil. Deterministic. Run:
    python3 tools/asset_gen/gen_all.py
"""
import os
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from pixel import Sheet, new_manifest, save_manifest

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'gen')


def main():
    t0 = time.time()
    os.makedirs(OUT, exist_ok=True)
    manifest = new_manifest()

    import characters, monsters, pets, npcs, tiles, props, effects, ui, icons, portraits, title

    jobs = [
        ('characters', characters.gen, 1024),
        ('monsters', monsters.gen, 1280),
        ('pets', pets.gen, 512),
        ('npcs', npcs.gen, 1024),
        ('props', props.gen, 1024),
        ('effects', effects.gen, 1024),
        ('icons', icons.gen, 512),
    ]
    for name, fn, width in jobs:
        sheet = Sheet(name, width)
        fn(sheet)
        sheet.save(OUT, manifest)
        print('  sheet %-12s %4d entries' % (name, len(sheet.entries)))

    sheet = Sheet('tiles', 1024)
    tile_meta = tiles.gen(sheet)
    sheet.save(OUT, manifest)
    manifest['tiles'] = tile_meta
    print('  sheet tiles        %4d entries (%d tile defs)' % (len(sheet.entries), len(tile_meta)))

    sheet = Sheet('ui', 1024)
    ui.gen(sheet, manifest)
    sheet.save(OUT, manifest)
    print('  sheet ui           %4d entries' % len(sheet.entries))

    sheet = Sheet('portraits', 512)
    portraits.gen(sheet)
    sheet.save(OUT, manifest)

    sheet = Sheet('title', 512)
    title.gen(sheet, OUT)
    sheet.save(OUT, manifest)
    manifest['sheets']['menu_bg'] = {'file': 'sheets/menu_bg.png', 'w': 640, 'h': 400}

    import fonts
    fonts.gen(OUT, manifest)
    print('  fonts: %d variants' % len(manifest['fonts']))

    import audio_sfx, audio_music
    audio_sfx.gen(OUT, manifest)
    audio_music.gen(OUT, manifest)
    n_sfx = sum(1 for a in manifest['audio'].values() if a['kind'] == 'sfx')
    n_mus = sum(1 for a in manifest['audio'].values() if a['kind'] == 'music')
    n_amb = sum(1 for a in manifest['audio'].values() if a['kind'] == 'ambient')
    print('  audio: %d sfx, %d music, %d ambience' % (n_sfx, n_mus, n_amb))

    save_manifest(manifest, OUT)
    print('manifest: %d sprites, %d tiles, %d audio  (%.1fs)' %
          (len(manifest['sprites']), len(manifest['tiles']),
           len(manifest['audio']), time.time() - t0))


if __name__ == '__main__':
    main()
