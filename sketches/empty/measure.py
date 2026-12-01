"""Measure ink edges in the measure-pass screenshots (2x) against the guides each element claims.

Horizontal: the measured left ink edge against its guide x (and the right edge where one is claimed).
Vertical: the measured ink box against the box the font metrics predict at the claimed baseline / cap line
(round digits overshoot their lines by design; the prediction includes that, so this checks the placement).
"""
import json, sys
from pathlib import Path
from PIL import Image

D = Path(__file__).parent / 'shots' / 'm'
rows = json.loads((D / 'expected.json').read_text())
S = 2.0
worst = {'x': (0, ''), 'xr': (0, ''), 'y': (0, ''), 'max': (0, '')}
lines = []
for r in rows:
    im = Image.open(r['file']).convert('L')
    w, h = im.size
    px = im.load()
    xs, ys = [], []
    for y in range(h):
        for x in range(w):
            if px[x, y] > 127:
                xs.append(x); ys.append(y)
    if not xs:
        lines.append(f"{r['frame']:10} {r['m']:9} NO INK"); continue
    L, R, T, B = min(xs) / S, (max(xs) + 1) / S, min(ys) / S, (max(ys) + 1) / S
    tag = f"{r['frame']} {r['m']}"
    dx = L - float(r['ex']) if r['ex'] != '' else 0.0
    dxr = R - float(r['exr']) if r['exr'] != '' else 0.0
    dyt = T - float(r['inkT']); dyb = B - float(r['inkB'])
    over = R - float(r['max']) if r['max'] != '' else -1
    for k, v in (('x', dx), ('xr', dxr), ('y', max(dyt, dyb, key=abs))):
        if abs(v) > abs(worst[k][0]): worst[k] = (v, tag)
    if over > worst['max'][0]: worst['max'] = (over, tag)
    lines.append(f"{r['frame']:10} {r['m']:9} F {r['F']:6.1f} inkL {L:7.2f} (guide {r['ex'] or '-':>6}, d {dx:+.2f})  inkR {R:7.2f}"
                 + (f" (guide {float(r['exr']):.0f}, d {dxr:+.2f})" if r['exr'] != '' else '')
                 + (f" (limit {float(r['max']):.0f}{', OVER' if over > 0 else ''})" if r['max'] != '' else '')
                 + f"  top d {dyt:+.2f}  bottom d {dyb:+.2f}  [{r['gy']}]")
print('\n'.join(lines))
print()
print(f"elements measured: {len(rows)}")
print(f"max |left ink - guide|: {abs(worst['x'][0]):.2f} px ({worst['x'][1]})")
print(f"max |right ink - guide| (C only): {abs(worst['xr'][0]):.2f} px ({worst['xr'][1]})")
print(f"max |ink box - metric prediction| vertical: {abs(worst['y'][0]):.2f} px ({worst['y'][1]})")
mx, mtag = worst['max']
print(f"band stop 302 crossed: {f'yes, {mx:.2f} px ({mtag})' if mx > 0 else 'no'}")
