#!/usr/bin/env python3
"""Expected frames for a morph that has no recording (strip card → pop, the overview, fixed entries): the prototype's
rule, one progress on a token spring carrying a rect and its corners from the source to the target (core.js popDrive /
apply, FX.tick), written in the recordings' format so compare_motion.py reads it as a reference.

    python3 ios/scripts/synth_motion.py SPRING KEY "x,y,w,h,rt,rb" "x,y,w,h,rt,rb" OUT.json [--from-log LOG --at-rest]

SPRING is a token name (pop, stack, ...); the two rects are the source and the target. With `--from-log LOG` the
source and target are read from a native probe log's first and last samples of KEY (the morph is then judged on its
flight between the ends the native build actually has; the ends themselves are judged by the still captures).
"""
import json, math, re, sys

TOKENS = 'ios/Offload/Offload/Generated/Tokens.swift'


def spring(name):
    src = open(TOKENS).read()
    m = re.search(r'static let %s = Spring\(mass: 1, stiffness: ([\d.]+), damping: ([\d.]+)\)' % name, src)
    return float(m.group(1)), float(m.group(2))


def flight(k, c, n=56, frame=1 / 60):
    # core.js popDrive: rAF ticks of dt (first 1/60), integrated at 1/240 (semi-implicit Euler); rest at |p−1| < .0015, |v| < .01
    p, v, out = 0.0, 0.0, [0.0]
    for _ in range(n - 1):
        t = frame
        while t > 1e-6:
            h = min(1 / 240, t); a = -k * (p - 1) - c * v; v += a * h; p += v * h; t -= h
        if abs(p - 1) < .0015 and abs(v) < .01: p, v = 1.0, 0.0
        out.append(p)
    return out


def main():
    a = sys.argv[1:]
    name, key, out = a[0], a[1], a[4]
    if '--from-log' in a:
        log = json.load(open(a[a.index('--from-log') + 1]))
        s = sorted((x for x in log['samples'] if x['k'] == key), key=lambda x: x.get('m', x['t']))
        f = lambda x: [x['x'], x['y'], x['w'], x['h'], x.get('rt', 0), x.get('rb', 0)]
        src, dst = f(s[0]), f(s[-1])
        m0 = s[0].get('m') or 0
        if m0 > 0:
            # the part did not exist before its first step (a pop's plate): its source is where that first frame
            # says it started, given the spring's progress at that time (value = src + (dst − src) · p)
            k, c = spring(name)
            fl = flight(k, c, n=int(m0 / (1000 / 60)) + 2)
            i = m0 / (1000 / 60); j = int(i); p0 = fl[j] + (fl[j + 1] - fl[j]) * (i - j)
            src = [(v - d * p0) / (1 - p0) for v, d in zip(src, dst)]
    else:
        src, dst = [float(v) for v in a[2].split(',')], [float(v) for v in a[3].split(',')]
    k, c = spring(name)
    frames = []
    for p in flight(k, c):
        q = max(0, min(1, p))
        v = [s + (d - s) * p for s, d in zip(src[:4], dst[:4])] + [s + (d - s) * q for s, d in zip(src[4:], dst[4:])]
        frames.append({key: dict(zip(['x', 'y', 'w', 'h', 'rt', 'rb'], [round(x, 2) for x in v]))})
    json.dump({'id': out, 'frameMs': 1000 / 60, 'spring': name, 'track': [key], 'frames': frames,
               'note': 'synthetic: the prototype rule (one progress on %s from source to target), not a recording' % name},
              open(out, 'w'))
    print('wrote %s: %s %s → %s' % (out, key, src, dst))


if __name__ == '__main__':
    main()
