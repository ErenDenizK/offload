#!/usr/bin/env python3
"""Compare a native MotionProbe log with the prototype's frame data (docs/native_parity.md §3 "Motion").

    python3 ios/scripts/compare_motion.py [--clock motion|wall] LOG.json REF.json SPEC [SPEC ...]

SPEC is `REFKEY[=>NATIVEKEY]:PROP`. PROP is one recorded property (x y w h rt rb o; `REF=NATIVE` when the native log
stores it under another field), `rect` (x, y, w, h judged together) or `radius` (rt, rb). The reference key is the
prototype's selector; `=>NATIVEKEY` names the native element when it is logged under another key.

The native curve is resampled on the reference's 16.667 ms grid (linearly between samples, held at its last value).
Time: `motion` (default when the log has it) is the motion clock the spring drivers step (each display frame's dt,
capped at 34 ms as the prototype's rAF loop caps it): a frame the loaded simulator drops does not stretch the curve.
`wall` is the time since the trigger; SwiftUI's own animations run on it.

`--norm` maps the native curve's own start and end onto the reference's (the flight's shape between the ends the
native layout has; the static offsets at the ends are reported as `end`). Use it where the still layout differs from
the recording's (a group title 56 tall against 50): the morph is judged, not the layout.

Alignment: the native curve is put in the reference's frame by its resting end (both end at rest; the static offset at
rest is reported as `end`, a layout question judged by the still captures), then shifted in time by the onset latency
that fits best (one latency for all properties of a rect). Per spec: the worst deviation over the flight (pt), settle
frames (first frame within 0.5 pt of the end, native / ref), the onset latency and the verdict: rect within 3 pt and
radius within 2 pt through the whole flight, settle within 2 frames.
"""
import json, sys

RECT, RADIUS = ('x', 'y', 'w', 'h'), ('rt', 'rb')
NORM = False
LIMIT = {'rect': 3.0, 'radius': 2.0}


def series(log, key, prop, clock):
    out = []
    for x in log['samples']:
        if x['k'] != key or x.get(prop) is None: continue
        if prop != 'o' and x.get('o') == 0: continue
        # on the motion clock, a sample logged before the first driver step is the start (m = 0)
        # wall times of a slowed run (-slowMotion k: the same curve k times longer) back on the real time scale
        t = (x.get('m') or 0) if clock == 'motion' else x['t'] / log.get('slow', 1)
        out.append((t, x[prop]))
    out.sort(key=lambda e: e[0])
    return out


def resample(s, n, dt, lat, start):
    def at(t):
        if t <= s[0][0]: return s[0][1]
        for (t0, v0), (t1, v1) in zip(s, s[1:]):
            if t0 <= t <= t1: return v0 + (v1 - v0) * (t - t0) / max(1e-9, t1 - t0)
        return s[-1][1]
    return [at(i * dt + lat) if i * dt + lat >= s[0][0] else start for i in range(n)]


def ref_at(r, i):
    # the reference between its frames: Catmull-Rom (the recorded curve is smooth; a straight line between 16.7 ms
    # frames would itself be off by up to ~1.5 pt where a spring turns fastest)
    if i <= 0: return r[0]
    if i >= len(r) - 1: return r[-1]
    k = int(i); f = i - k
    p0, p1, p2, p3 = r[max(0, k - 1)], r[k], r[k + 1], r[min(len(r) - 1, k + 2)]
    return .5 * (2 * p1 + (-p0 + p2) * f + (2 * p0 - 5 * p1 + 4 * p2 - p3) * f * f + (-p0 + 3 * p1 - 3 * p2 + p3) * f ** 3)


def pointwise(s, r, dt, shift):
    # each native sample against the reference at the same time: the native curve is judged where it was drawn,
    # never between two of its frames (a loaded simulator draws every second or third frame)
    return max(abs(v - ref_at(r, (t - shift) / dt)) for t, v in s)


def settle(c, tol=.5):
    end = c[-1]
    for i in range(len(c)):
        if all(abs(v - end) <= tol for v in c[i:]): return i
    return len(c)


def compare(log, ref, spec, clock):
    keys, prop = spec.rsplit(':', 1)
    rkey, nkey = (keys.split('=>') + [None])[:2]
    nkey = nkey or rkey
    props = RECT if prop == 'rect' else RADIUS if prop == 'radius' else (prop,)
    dt = ref['frameMs']
    curves = {}
    for p in props:
        rp, np_ = (p.split('=') + [None])[:2]
        np_ = np_ or rp
        # a frame where the part is invisible (o = 0: a piece folded into its title) records a meaningless rect
        hidden = lambda f: (f.get(rkey) or {}).get('o') == 0 and rp != 'o'
        r = [None if hidden(f) else (f.get(rkey) or {}).get(rp) for f in ref['frames']]
        # a part recorded only in part of the flight (a pop's plate exists while it moves): compare where it exists
        idx = [i for i, v in enumerate(r) if v is not None]
        # the longest visible stretch (a piece that gathers is reset to its layout place once hidden and removed)
        runs, cur = [], []
        for i in idx:
            if cur and i != cur[-1] + 1: runs.append(cur); cur = []
            cur.append(i)
        if cur: runs.append(cur)
        if runs: idx = max(runs, key=len); r = [v if i in idx else None for i, v in enumerate(r)]
        s = series(log, nkey, np_, clock)
        if not idx or not s: return {'spec': spec, 'missing': 'native %d, ref %d' % (len(s), len(idx))}
        r = r[idx[0]:idx[-1] + 1]
        r = [v if v is not None else r[0] for v in r]
        curves[rp] = (r, s, idx[0])
    # end alignment per property; the latency is shared (fitted on the property that moves most)
    for rp, (r, s, i0) in curves.items():
        off = s[-1][1] - r[-1]
        if NORM and abs(s[-1][1] - s[0][1]) >= .5 and abs(r[-1] - r[0]) >= .5:
            # both ends mapped onto the reference's: the flight's shape between the native build's own ends (their
            # static offsets, reported as `end`, are layout questions the still captures judge)
            n0, n1 = s[0][1], s[-1][1]
            off = max(abs(n0 - r[0]), abs(n1 - r[-1]))
            s = [(t, r[0] + (v - n0) * (r[-1] - r[0]) / (n1 - n0)) for t, v in s]
            curves[rp] = (r, s, i0, off); continue
        s = [(t, v - off) for t, v in s]
        curves[rp] = (r, s, i0, off)
    # the motion clock starts at the trigger: with no sample logged before the first step (nothing re-laid out until
    # the driver moved), the start is the start the alignment gives
    for rp, (r, s, i0, off) in curves.items():
        if clock == 'motion' and s[0][0] > 0: curves[rp] = (r, [(0, r[0])] + s, i0, off)
    lead = max(curves, key=lambda p: max(abs(v - curves[p][0][0]) for v in curves[p][0]))
    r, s, i0, _ = curves[lead]
    lat = min(range(-80, 401), key=lambda L: pointwise(s, r, dt, L + i0 * dt))
    res = {'spec': spec, 'lat': lat, 'worst': 0, 'span': 0, 'end': 0, 'settle': (0, 0), 'props': {}}
    for rp, (r, s, i0, off) in curves.items():
        n = resample(s, len(r), dt, lat + i0 * dt, r[0])
        worst = pointwise(s, r, dt, lat + i0 * dt)
        span = max(abs(v - r[0]) for v in r)
        res['props'][rp] = (worst, span, settle(n), settle(r), off)
        res['worst'] = max(res['worst'], worst); res['end'] = max(res['end'], abs(off))
        if span >= res['span']: res['span'] = span; res['settle'] = (settle(n), settle(r))
    kind = 'rect' if prop == 'rect' or prop in RECT else 'radius' if prop in ('radius',) + RADIUS else 'other'
    limit = LIMIT.get(kind, max(.02 * res['span'], .02))
    res['kind'] = kind
    res['ok'] = res['worst'] <= limit and abs(res['settle'][0] - res['settle'][1]) <= 2
    return res


def main():
    args = sys.argv[1:]
    clock = None
    global NORM
    while args and args[0].startswith('--'):
        if args[0] == '--clock': clock = args[1]; args = args[2:]
        elif args[0] == '--norm': NORM = True; args = args[1:]
    log, ref = json.load(open(args[0])), json.load(open(args[1]))
    if clock is None: clock = 'motion' if any((x.get('m') or 0) > 0 for x in log['samples']) else 'wall'
    print('clock: %s' % clock)
    for spec in args[2:]:
        r = compare(log, ref, spec, clock)
        if 'missing' in r: print('%-44s no data (%s)' % (spec, r['missing'])); continue
        detail = '  '.join('%s %.2f/%.1f' % (p, v[0], v[1]) for p, v in r['props'].items())
        print('%-44s worst %5.2f pt  span %6.1f  end %5.2f  settle %2d/%2d  lat %4d ms  %s   [%s]'
              % (spec, r['worst'], r['span'], r['end'], r['settle'][0], r['settle'][1], r['lat'], 'pass' if r['ok'] else 'FAIL', detail))


if __name__ == '__main__':
    main()
