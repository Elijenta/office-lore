"""Cuts the advent drawings into separate things and embeds them (WebP) in index.html, between the ADVENT_ART markers.
  python3 build_advent_images.py          (needs numpy + scipy + Pillow)
Sources in character-images/theme/advent/: advent-stuff2.png (what everybody gets), advent-stuff1.png (the 12 personal
things), advent-bed.png and advent-hut.png (the hut on the market). The things are found as separate shapes and named by reading order."""
import base64, io, os, re, sys
import numpy as np
from PIL import Image
from scipy import ndimage as ndi

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SRC = os.path.join(ROOT, 'character-images', 'theme', 'advent')
HTML = os.path.join(ROOT, 'index.html')
SHEETS = {                                    # file -> the names, row by row from left to right
    'advent-stuff2.png': [['sock', 'globe', 'house'], ['reindeer', 'candles'], ['wreath', 'nutcracker']],
    'advent-stuff1.png': [['sled', 'cocoa', 'snowman', 'poinsettia'], ['angel', 'gifts', 'train', 'skates'], ['lantern', 'gluhwein', 'penguin', 'drum']],
}

def cut(path, rows):
    im = Image.open(path).convert('RGBA')
    a = np.array(im)
    solid = a[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(solid, iterations=3))
    want = sum(len(r) for r in rows)
    sizes = ndi.sum(solid, lab, range(1, n + 1))
    main = [i + 1 for i in np.argsort(sizes)[::-1][:want]]
    assert len(main) == want, f'{path}: found only {len(main)} shapes'
    boxes = ndi.find_objects(lab)
    owner = {i: i for i in main}
    centre = lambda i: ((boxes[i - 1][0].start + boxes[i - 1][0].stop) / 2, (boxes[i - 1][1].start + boxes[i - 1][1].stop) / 2)
    def distance(p, i):                       # from a point to the box of a main shape
        ys, xs = boxes[i - 1]
        return np.hypot(max(ys.start - p[0], 0, p[0] - ys.stop), max(xs.start - p[1], 0, p[1] - xs.stop))
    for i in range(1, n + 1):                 # loose bits (a rope, a snowflake) belong to the nearest thing
        if i in owner or sizes[i - 1] < 25: continue
        best = min(main, key=lambda m: distance(centre(i), m))
        if distance(centre(i), best) < 40: owner[i] = best
    ordered = sorted(main, key=lambda i: centre(i)[0])
    out, k = {}, 0
    for row in rows:
        group = sorted(ordered[k:k + len(row)], key=lambda i: centre(i)[1]); k += len(row)
        for name, m in zip(row, group):
            mask = np.isin(lab, [i for i, o in owner.items() if o == m])
            piece = a.copy(); piece[..., 3] = np.where(mask, piece[..., 3], 0)
            p = Image.fromarray(piece, 'RGBA')
            out[name] = p.crop(p.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox())
    return out

def uri(im, longest):
    im = im.copy(); im.thumbnail((longest, longest), Image.LANCZOS)
    buf = io.BytesIO(); im.save(buf, 'WEBP', quality=90, method=6)
    return 'data:image/webp;base64,' + base64.b64encode(buf.getvalue()).decode(), im.size

items = {}
for f, rows in SHEETS.items():
    items.update(cut(os.path.join(SRC, f), rows))
for name, file in [('gift_atti', 'cadeau-Atti.png'), ('gift_elien', 'cadeau-Elien.png'), ('gift_nick', 'cadeau-Nick.png')]:   # the presents the Sint brings
    path = os.path.join(ROOT, 'character-images', 'theme', 'sinterklaas', file)
    if os.path.exists(path):
        gift = Image.open(path).convert('RGBA')
        items[name] = gift.crop(gift.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox())
bed_path = os.path.join(SRC, 'advent-bed.png')   # everybody gets it with the door of 10 December (0104)
if os.path.exists(bed_path):
    bed = Image.open(bed_path).convert('RGBA')
    items['bed'] = bed.crop(bed.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox())
frame_path = os.path.join(ROOT, 'furniture-images', 'algemeen', 'kader1.png')   # the group picture everybody gets with door 1 (0105)
if os.path.exists(frame_path):
    pic = np.array(Image.open(frame_path).convert('RGBA'))
    pic[..., 3] = np.where(ndi.binary_dilation(pic[..., 3] > 232, iterations=2), pic[..., 3], 0)   # without the glow around the frame
    frame = Image.fromarray(pic)
    items['frame'] = frame.crop(frame.getchannel('A').point(lambda v: 255 if v > 20 else 0).getbbox())
lines = []
for name, im in items.items():
    data, (w, h) = uri(im, {'bed': 520, 'frame': 640}.get(name, 240))
    lines.append(f"    {name}: {{ r: {h / w:.3f}, src: '{data}' }},")
hut = Image.open(os.path.join(SRC, 'advent-hut.png')).convert('RGBA')
hut = hut.crop(hut.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox())
hut_data, _ = uri(hut, 560)
sint_path = os.path.join(ROOT, 'character-images', 'theme', 'sinterklaas', 'sinterklaas.png')   # visits behind the door of 6 December
sint_data = 'null'
if os.path.exists(sint_path):
    sint = Image.open(sint_path).convert('RGBA')
    sint = sint.crop(sint.getchannel('A').point(lambda v: 255 if v > 12 else 0).getbbox())
    sint_data = "'" + uri(sint, 440)[0] + "'"
block = ("/* ADVENT_ART:START (generated by supabase/tools/build_advent_images.py) */\n"
         "const ADVENT_ART = {\n  hut: '" + hut_data + "',\n  sint: " + sint_data + ",\n  items: {\n" + '\n'.join(lines) + "\n  },\n};\n/* ADVENT_ART:END */")
s = open(HTML, encoding='utf-8').read()
if '/* ADVENT_ART:START' in s:
    s = re.sub(r'/\* ADVENT_ART:START.*?ADVENT_ART:END \*/', lambda m: block, s, flags=re.S)
else:
    old = "const ADVENT_ART = { hut: null, items: {} };"
    assert s.count(old) == 1
    s = s.replace(old, block)
open(HTML, 'w', encoding='utf-8').write(s)
if len(sys.argv) > 1:                         # optional: a contact sheet to check the cuts
    sheet = Image.new('RGBA', (260 * 5, 260 * 5), (120, 160, 140, 255))
    for i, (name, im) in enumerate(items.items()):
        t = im.copy(); t.thumbnail((240, 240))
        sheet.alpha_composite(t, (i % 5 * 260 + (260 - t.width) // 2, i // 5 * 260 + (260 - t.height) // 2))
        from PIL import ImageDraw
        ImageDraw.Draw(sheet).text((i % 5 * 260 + 6, i // 5 * 260 + 6), name, fill=(0, 0, 0, 255))
    sheet.convert('RGB').save(sys.argv[1], quality=88)
print('embedded', len(items), 'advent things, the hut' + ('' if sint_data == 'null' else ' and Sinterklaas') + ',', len(block) // 1024, 'KB')
