"""Takes every picture that is embedded in index.html (base64) out into its own file under art/, as WebP, so the app itself stays small.
  python3 externalize_images.py            (needs Pillow)
Run it again after one of the build_*_images.py scripts (they embed their pictures in index.html again). Safe to repeat: the same
picture always gets the same file name. The name ends in a fingerprint of the content, so browsers may keep a file forever
(see vercel.json): a changed picture simply gets a new name."""
import base64, hashlib, io, os, re
from concurrent.futures import ProcessPoolExecutor
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
HTML = os.path.join(ROOT, 'index.html')
URI = re.compile(r'data:image/(png|webp|jpeg);base64,([A-Za-z0-9+/]{2000,}={0,2})')
QUALITY = 92

def convert(job):
    kind, b64 = job
    raw = base64.b64decode(b64)
    if kind == 'webp':
        return raw, 'webp'
    im = Image.open(io.BytesIO(raw)); im.load()
    out = io.BytesIO()
    im.convert('RGBA').save(out, 'WEBP', quality=QUALITY, alpha_quality=100, method=6)
    return (out.getvalue(), 'webp') if len(out.getvalue()) < len(raw) else (raw, 'jpg' if kind == 'jpeg' else kind)

def main():
    html = open(HTML, encoding='utf-8').read()
    found = list(URI.finditer(html))
    if not found:
        print('nothing embedded: index.html is already clean'); return
    consts = [(m.start(), m.group(1)) for m in re.finditer(r'(?:^|\n)\s*(?:(?:const|let|var)\s+|Object\.assign\()([A-Z][A-Z0-9_]{3,})\b', html)]
    def group_and_name(pos):
        group = next((name for at, name in reversed(consts) if at < pos), 'misc')
        keys = re.findall(r"""([A-Za-z0-9_-]+)['"\]]*\s*(?::\s*\{[^{}]*?src\s*:|[:=])\s*['"]$""", html[max(0, pos - 160):pos])
        return group.lower().replace('_', '-'), (keys[-1] if keys and keys[-1] != 'src' else 'art')
    with ProcessPoolExecutor() as pool:
        results = list(pool.map(convert, [(m.group(1), m.group(2)) for m in found]))
    pieces, last, before, after = [], 0, 0, 0
    for m, (data, ext) in zip(found, results):
        group, name = group_and_name(m.start())
        path = f'art/{group}/{name}-{hashlib.sha256(data).hexdigest()[:10]}.{ext}'
        full = os.path.join(ROOT, path)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, 'wb') as f:
            f.write(data)
        pieces += [html[last:m.start()], path]; last = m.end()
        before += len(m.group(0)); after += len(data)
    pieces.append(html[last:])
    new = ''.join(pieces)
    open(HTML, 'w', encoding='utf-8').write(new)
    print(f'{len(found)} pictures moved out: {before / 1e6:.1f} MB embedded -> {after / 1e6:.1f} MB in art/; index.html {len(html) / 1e6:.1f} MB -> {len(new) / 1e6:.2f} MB')

if __name__ == '__main__':
    main()
