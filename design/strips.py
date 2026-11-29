#!/usr/bin/env python3
"""Tile each motion's raw frames (design/reference/frames/<motion>/NNN.png, 390 × 780) into one contact strip
design/reference/motion/<motion>.jpg: frames at half size, 10 per row, each labelled with its frame number and its
time in ms. The raw frames stay out of git (re-made by design/capture.js); the strips and the JSON are the reference.

    python3 design/strips.py
"""
import json
import pathlib

from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parent
FR, MOT = ROOT / 'reference' / 'frames', ROOT / 'reference' / 'motion'
COLS, W, H = 10, 195, 390

for d in sorted(p for p in FR.iterdir() if p.is_dir()):
    files = sorted(d.glob('*.png'))
    if not files:
        continue
    meta = json.loads((MOT / (d.name + '.json')).read_text()) if (MOT / (d.name + '.json')).exists() else {'frames': []}
    times = {f['$']['i']: f['$']['t'] for f in meta['frames']}
    rows = (len(files) + COLS - 1) // COLS
    sheet = Image.new('RGB', (COLS * (W + 4) + 4, rows * (H + 22) + 4), (12, 12, 14))
    g = ImageDraw.Draw(sheet)
    for i, f in enumerate(files):
        im = Image.open(f).convert('RGB').resize((W, H), Image.LANCZOS)
        x, y = 4 + (i % COLS) * (W + 4), 4 + (i // COLS) * (H + 22)
        sheet.paste(im, (x, y + 18))
        g.text((x + 2, y + 3), '#%d  %s ms' % (i, times.get(i, '?')), fill=(200, 210, 220))
    out = MOT / (d.name + '.jpg')
    sheet.save(out, quality=82, optimize=True)
    print('%s: %d frames → %s (%d KB)' % (d.name, len(files), out.relative_to(ROOT.parent), out.stat().st_size // 1024))
