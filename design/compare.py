#!/usr/bin/env python3
"""Compare native captures against the prototype's goldens: alignment, per-region colour difference, layout offsets.

    python3 design/compare.py CANDIDATE_DIR [--golden design/reference/golden] [--out design/reports/parity]
                              [--only id,id] [--crop X,Y,W,H] [--selftest]

CANDIDATE_DIR holds <state>.png files named as in design/reference/manifest.json (the debug Gallery renders the same
state ids; the Mac script saves simulator screenshots under those names). Each candidate is the 390 × 780 pt surface
at any pixel scale; --crop (in candidate pixels) cuts it out of a full-screen screenshot first.

For each state:
  1. both images go to the golden's size (780 × 1560 at ×2); the candidate is shifted by the global offset found by phase
     correlation (±24 pt), which is reported, not hidden;
  2. per region (manifest regions: the data-k rects the capture measured, in pt, plus the whole frame and the pop card):
     mean and 95th-percentile CIEDE2000, share of pixels over the tolerance, and the region's own residual offset
     (phase correlation inside the region) in pt;
  3. a heat map PNG (ΔE00 clipped at 10) and the verdict against docs/native_parity.md tolerances.
Writes <out>/report.md and <out>/report.json. Needs Pillow and NumPy (both present here); nothing else.
"""
import argparse
import json
import pathlib
import sys

try:
    import numpy as np
    from PIL import Image
except ImportError:  # pragma: no cover
    sys.exit('compare.py needs Pillow and NumPy: python3 -m pip install pillow numpy')

ROOT = pathlib.Path(__file__).resolve().parent.parent
SCALE = 2  # golden pixels per pt (set from the golden's width at run time: width / 390)
# tolerances (docs/native_parity.md, "Accepted differences"): background regions are judged loosely (the light moves
# and the web dithers), text regions by layout offset first (rasterisers differ), solid shapes by colour
TOL = {'frame': {'p95': 6.0, 'mean': 3.0}, 'region': {'p95': 5.0, 'mean': 2.0, 'offset_pt': 1.0}, 'over_share': 0.05, 'de_over': 8.0}


def srgb_to_lab(img):
    a = img.astype(np.float64) / 255.0
    a = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4)
    M = np.array([[0.4124564, 0.3575761, 0.1804375], [0.2126729, 0.7151522, 0.0721750], [0.0193339, 0.1191920, 0.9503041]])
    xyz = a @ M.T / np.array([0.95047, 1.0, 1.08883])
    f = np.where(xyz > (6 / 29) ** 3, np.cbrt(xyz), xyz / (3 * (6 / 29) ** 2) + 4 / 29)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)


def de2000(l1, l2):
    L1, a1, b1 = l1[..., 0], l1[..., 1], l1[..., 2]
    L2, a2, b2 = l2[..., 0], l2[..., 1], l2[..., 2]
    C1, C2 = np.hypot(a1, b1), np.hypot(a2, b2)
    Cm = (C1 + C2) / 2
    G = 0.5 * (1 - np.sqrt(Cm ** 7 / (Cm ** 7 + 25 ** 7)))
    a1p, a2p = a1 * (1 + G), a2 * (1 + G)
    C1p, C2p = np.hypot(a1p, b1), np.hypot(a2p, b2)
    h1p, h2p = np.degrees(np.arctan2(b1, a1p)) % 360, np.degrees(np.arctan2(b2, a2p)) % 360
    dLp, dCp = L2 - L1, C2p - C1p
    dh = h2p - h1p
    dh = np.where(C1p * C2p == 0, 0, np.where(dh > 180, dh - 360, np.where(dh < -180, dh + 360, dh)))
    dHp = 2 * np.sqrt(C1p * C2p) * np.sin(np.radians(dh / 2))
    Lm, Cmp = (L1 + L2) / 2, (C1p + C2p) / 2
    hs = h1p + h2p
    hm = np.where(C1p * C2p == 0, hs, np.where(np.abs(h1p - h2p) <= 180, hs / 2, np.where(hs < 360, (hs + 360) / 2, (hs - 360) / 2)))
    T = 1 - 0.17 * np.cos(np.radians(hm - 30)) + 0.24 * np.cos(np.radians(2 * hm)) + 0.32 * np.cos(np.radians(3 * hm + 6)) - 0.20 * np.cos(np.radians(4 * hm - 63))
    dTh = 30 * np.exp(-((hm - 275) / 25) ** 2)
    Rc = 2 * np.sqrt(Cmp ** 7 / (Cmp ** 7 + 25 ** 7))
    Sl = 1 + 0.015 * (Lm - 50) ** 2 / np.sqrt(20 + (Lm - 50) ** 2)
    Sc, Sh = 1 + 0.045 * Cmp, 1 + 0.015 * Cmp * T
    Rt = -np.sin(np.radians(2 * dTh)) * Rc
    return np.sqrt((dLp / Sl) ** 2 + (dCp / Sc) ** 2 + (dHp / Sh) ** 2 + Rt * (dCp / Sc) * (dHp / Sh))


def offset(a, b, limit):
    """Translation (dy, dx) in pixels that moves b onto a, by phase correlation on luminance."""
    ga, gb = a.mean(-1), b.mean(-1)
    ga, gb = ga - ga.mean(), gb - gb.mean()
    win = np.outer(np.hanning(ga.shape[0]), np.hanning(ga.shape[1]))
    F = np.fft.fft2(ga * win) * np.conj(np.fft.fft2(gb * win))
    r = np.fft.ifft2(F / (np.abs(F) + 1e-9)).real
    h, w = r.shape
    best, by, bx = -1e9, 0, 0
    for dy in range(-limit, limit + 1):
        for dx in range(-limit, limit + 1):
            v = r[dy % h, dx % w]
            if v > best:
                best, by, bx = v, dy, dx
    return by, bx


def shift(img, dy, dx):
    out = np.zeros_like(img)
    h, w = img.shape[:2]
    ys, yd = (slice(0, h - dy), slice(dy, h)) if dy >= 0 else (slice(-dy, h), slice(0, h + dy))
    xs, xd = (slice(0, w - dx), slice(dx, w)) if dx >= 0 else (slice(-dx, w), slice(0, w + dx))
    out[yd, xd] = img[ys, xs]
    return out


def load(p, size, crop=None):
    im = Image.open(p).convert('RGB')
    if crop:
        x, y, w, h = crop
        im = im.crop((x, y, x + w, y + h))
    if im.size != size:
        im = im.resize(size, Image.LANCZOS)
    return np.asarray(im)


def compare_one(sid, entry, gold_p, cand_p, out, crop):
    global SCALE
    g = np.asarray(Image.open(gold_p).convert('RGB'))
    H, W = g.shape[:2]
    SCALE = max(1, round(W / 390))
    c = load(cand_p, (W, H), crop)
    # global offset on a 1/3 scale copy (1 px = 1 pt), then refined at full scale
    small = lambda a: np.asarray(Image.fromarray(a).resize((W // SCALE, H // SCALE), Image.BILINEAR)).astype(np.float64)
    dy, dx = offset(small(g), small(c), 24)
    c = shift(c, dy * SCALE, dx * SCALE)
    lg, lc = srgb_to_lab(g), srgb_to_lab(c)
    de = de2000(lg, lc)
    regions = {'frame': [0, 0, W / SCALE, H / SCALE]}
    data = entry.get('data', {})
    for k in entry.get('regions', []):
        if k in data.get('regionsAll', {}):
            regions[k] = data['regionsAll'][k]
    if data.get('popCard'):
        regions['pop.card'] = data['popCard']
    res = {'globalOffsetPt': [dx, dy], 'regions': {}}
    for name, (x, y, w, h) in regions.items():
        x0, y0 = max(0, int(x * SCALE)), max(0, int(y * SCALE))
        x1, y1 = min(W, int((x + w) * SCALE)), min(H, int((y + h) * SCALE))
        if x1 - x0 < 6 or y1 - y0 < 6:
            continue
        d = de[y0:y1, x0:x1]
        ry, rx = (0, 0) if name == 'frame' else offset(g[y0:y1, x0:x1].astype(np.float64), c[y0:y1, x0:x1].astype(np.float64), 3 * SCALE)
        r = {'rectPt': [round(v, 1) for v in (x, y, w, h)], 'meanDE': round(float(d.mean()), 2), 'p95DE': round(float(np.percentile(d, 95)), 2),
             'overShare': round(float((d > TOL['de_over']).mean()), 4), 'offsetPt': [round(rx / SCALE, 2), round(ry / SCALE, 2)]}
        tol = TOL['frame'] if name == 'frame' else TOL['region']
        r['pass'] = r['p95DE'] <= tol['p95'] and r['meanDE'] <= tol['mean'] and r['overShare'] <= TOL['over_share'] and (name == 'frame' or max(map(abs, r['offsetPt'])) <= TOL['region']['offset_pt'])
        res['regions'][name] = r
    res['pass'] = all(r['pass'] for r in res['regions'].values()) and max(abs(dx), abs(dy)) <= 1
    heat = np.clip(de / 10.0, 0, 1)
    hm = np.stack([heat * 255, (1 - np.abs(heat - .5) * 2) * 160, (1 - heat) * 90], -1).astype(np.uint8)
    Image.fromarray(hm).resize((W // SCALE, H // SCALE)).save(out / ('%s.heat.png' % sid))
    return res


def selftest(out):
    """The golden against itself (all zero) and against a copy moved 2 pt right, 1 pt down with a tint (both found)."""
    mf = json.loads((ROOT / 'design/reference/manifest.json').read_text())
    sid = 'home.light' if 'home.light' in mf['states'] else sorted(mf['states'])[0]
    gp = ROOT / 'design/reference' / mf['states'][sid]['file']
    tmp = out / 'selftest'
    tmp.mkdir(parents=True, exist_ok=True)
    g = np.asarray(Image.open(gp).convert('RGB'))
    Image.fromarray(g).save(tmp / 'same.png')
    sc = max(1, round(g.shape[1] / 390))
    moved = shift(g, 1 * sc, 2 * sc).astype(np.int16)
    moved[..., 0] = np.clip(moved[..., 0] + 6, 0, 255)
    Image.fromarray(moved.astype(np.uint8)).save(tmp / 'moved.png')
    a = compare_one(sid, mf['states'][sid], gp, tmp / 'same.png', tmp, None)
    b = compare_one(sid, mf['states'][sid], gp, tmp / 'moved.png', tmp, None)
    ok = a['pass'] and a['regions']['frame']['meanDE'] == 0 and b['globalOffsetPt'] == [-2, -1] and not b['pass']
    print('selftest %s: identical → pass %s (ΔE %s); moved (2, 1) pt + tint → offset found %s, pass %s' % ('ok' if ok else 'FAIL', a['pass'], a['regions']['frame']['meanDE'], b['globalOffsetPt'], b['pass']))
    return ok


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('candidates', nargs='?')
    ap.add_argument('--golden', default=str(ROOT / 'design/reference'))
    ap.add_argument('--out', default=str(ROOT / 'design/reports/parity'))
    ap.add_argument('--only')
    ap.add_argument('--crop')
    ap.add_argument('--selftest', action='store_true')
    a = ap.parse_args()
    out = pathlib.Path(a.out)
    out.mkdir(parents=True, exist_ok=True)
    if a.selftest:
        sys.exit(0 if selftest(out) else 1)
    if not a.candidates:
        ap.error('give CANDIDATE_DIR or --selftest')
    ref = pathlib.Path(a.golden)
    mf = json.loads((ref / 'manifest.json').read_text())
    crop = [int(v) for v in a.crop.split(',')] if a.crop else None
    only = set(a.only.split(',')) if a.only else None
    results, lines = {}, ['# Parity report', '', 'Tolerances: docs/native_parity.md. ΔE = CIEDE2000; offsets in pt (candidate → golden).', '',
                          '| state | pass | global offset | frame mean / p95 ΔE | worst region (p95 ΔE, offset) |', '|---|---|---|---|---|']
    for sid, e in sorted(mf['states'].items()):
        if only and sid not in only:
            continue
        cp = pathlib.Path(a.candidates) / ('%s.png' % sid)
        if not cp.exists():
            results[sid] = {'missing': True}
            lines.append('| %s | missing | | | |' % sid)
            continue
        r = compare_one(sid, e, ref / e['file'], cp, out, crop)
        results[sid] = r
        fr = r['regions']['frame']
        worst = max((v for k, v in r['regions'].items() if k != 'frame'), key=lambda v: v['p95DE'], default=None)
        wn = [k for k, v in r['regions'].items() if v is worst][0] if worst else ''
        lines.append('| %s | %s | %s | %s / %s | %s |' % (sid, 'yes' if r['pass'] else 'no', r['globalOffsetPt'], fr['meanDE'], fr['p95DE'], '%s (%s, %s)' % (wn, worst['p95DE'], worst['offsetPt']) if worst else ''))
    (out / 'report.json').write_text(json.dumps(results, indent=1, sort_keys=True) + '\n')
    (out / 'report.md').write_text('\n'.join(lines) + '\n')
    n = sum(1 for r in results.values() if r.get('pass'))
    print('%d / %d states pass; report: %s' % (n, len(results), out / 'report.md'))


if __name__ == '__main__':
    main()
