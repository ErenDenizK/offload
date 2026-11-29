#!/usr/bin/env python3
"""Pack what design/capture.js wrote, for git.

1. Goldens: design/reference/frames/_golden/<state>.png → design/reference/golden/<state>.webp, lossless WebP
   (checked pixel for pixel after writing; about half the size of PNG, so 50 states fit in ~20 MB).
2. One small contact sheet per motion: design/reference/motion/<motion>.jpg.

Twelve frames sampled evenly from the trigger to the frame where every tracked property has settled (read from the
motion's JSON), at 130 × 260 each, in two rows of six, labelled with frame number and page time in ms. The raw
frames (design/reference/frames/, git-ignored) come from design/capture.js; the JSON is the reference for curves.

    python3 design/pack.py      (design/capture.js runs it at the end)
"""
import json
import pathlib

import numpy as np

from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent
FR, MOT = ROOT / 'reference' / 'frames', ROOT / 'reference' / 'motion'
N, COLS, W, H = 12, 6, 130, 260
GSRC, GOLD = FR / '_golden', ROOT / 'reference' / 'golden'

GOLD.mkdir(parents=True, exist_ok=True)
for f in sorted(GSRC.glob('*.png')) if GSRC.exists() else []:
    im = Image.open(f).convert('RGB')
    out = GOLD / (f.stem + '.webp')
    im.save(out, 'WEBP', lossless=True, quality=100, method=4)
    if not (np.asarray(Image.open(out).convert('RGB')) == np.asarray(im)).all():
        raise SystemExit('lossless check failed: %s' % out)
    print('golden %s → %s (%d KB)' % (f.name, out.relative_to(ROOT.parent), out.stat().st_size // 1024))


def settled_at(frames):
    strip = lambda f: json.dumps({k: v for k, v in f.items() if k != '$'} | {'p': f['$'].get('p')}, sort_keys=True)
    last = strip(frames[-1])
    for i in range(len(frames) - 1, -1, -1):
        if strip(frames[i]) != last:
            return min(len(frames) - 1, i + 1)
    return 0


for d in sorted(p for p in FR.iterdir() if p.is_dir() and not p.name.startswith('_')) if FR.exists() else []:
    files = sorted(d.glob('*.png'))
    jp = MOT / (d.name + '.json')
    if not files or not jp.exists():
        continue
    frames = json.loads(jp.read_text())['frames']
    end = max(N - 1, settled_at(frames))
    end = min(end, len(files) - 1)
    pick = sorted({round(i * end / (N - 1)) for i in range(N)})
    rows = (len(pick) + COLS - 1) // COLS
    sheet = Image.new('RGB', (COLS * (W + 4) + 4, rows * (H + 18) + 4), (12, 12, 14))
    g = ImageDraw.Draw(sheet)
    for n, i in enumerate(pick):
        im = Image.open(files[i]).convert('RGB').resize((W, H), Image.LANCZOS)
        x, y = 4 + (n % COLS) * (W + 4), 4 + (n // COLS) * (H + 18)
        sheet.paste(im, (x, y + 14))
        g.text((x + 2, y + 1), '#%d %s ms' % (i, frames[i]['$']['t'] if i < len(frames) else '?'), fill=(200, 210, 220))
    out = MOT / (d.name + '.jpg')
    sheet.save(out, quality=78, optimize=True)
    print('%s: frames %s → %s (%d KB)' % (d.name, pick, out.relative_to(ROOT.parent), out.stat().st_size // 1024))
