"""Builds 4x nearest-neighbor contact sheets for visual review."""
import os
import sys

from PIL import Image

OUT = os.path.join(os.path.dirname(__file__), '..', '..', 'assets', 'gen')
DOCS = os.path.join(os.path.dirname(__file__), '..', '..', 'docs', 'screenshots')


def contact(sheet_name, scale=4, bg=(34, 28, 48, 255)):
    src = os.path.join(OUT, 'sheets', sheet_name + '.png')
    if not os.path.exists(src):
        return None
    img = Image.open(src).convert('RGBA')
    img = img.resize((img.width * scale, img.height * scale), Image.NEAREST)
    base = Image.new('RGBA', img.size, bg)
    base.alpha_composite(img)
    os.makedirs(DOCS, exist_ok=True)
    p = os.path.join(DOCS, 'preview_%s.png' % sheet_name)
    base.convert('RGB').save(p)
    return p


if __name__ == '__main__':
    for name in sys.argv[1:]:
        print(contact(name))
