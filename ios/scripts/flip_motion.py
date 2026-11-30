#!/usr/bin/env python3
"""Mid-flight reversal check (motion runs group.flip / dayline.flip: open, then close at 40 % of the stack flight).

    python3 ios/scripts/flip_motion.py [--keys REGEX] LOG.json [LOG.json ...]

The prototype (core.js FX.to + moving(el)) turns a piece that is already moving at once, from its value and velocity;
only a piece at rest waits its stagger. Each moving piece is a spring along one line (its rect, or its opacity when
the rect does not move): before the flip it follows the `stack` spring from its own start t0 (fitted), after it the
same spring from the value and velocity it had at the flip, back to where it started. Per piece:

- hold: the delay before it turns, the time shift τ ≥ 0 that best fits "the old flight goes on for τ, then the spring
  turns from there" (0 = it turned on the flip; a stagger shows as τ ≈ its stagger);
- err: the largest gap between the drawn curve after the flip and the τ = 0 turn (pt, or opacity for a fade);
- step: the largest frame-to-frame step within three frames of the flip against the largest anywhere (a jump shows
  as a step near the flip larger than the flight's own).

Pieces at rest at the flip (not started yet) must stay where they rest: their drift is reported.
Times are real time (a slowed run's wall clock divided by k).
"""
import json, math, os, re, sys

FRAME = 1000 / 60
TOKENS = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../Offload/Offload/Generated/Tokens.swift')


def spring(name='stack'):
    m = re.search(r'static let %s = Spring\(mass: 1, stiffness: ([\d.]+), damping: ([\d.]+)\)' % name, open(TOKENS).read())
    return float(m.group(1)), float(m.group(2))


K, C = spring()


def run(x, v, target, ms, h=1 / 2000):
    """The spring from (x, v) towards target for ms milliseconds: [(t ms, x, v)] every 0.5 ms."""
    out, t = [(0.0, x, v)], 0.0
    while t < ms:
        a = -K * (x - target) - C * v; v += a * h; x += v * h; t += h * 1000; out.append((t, x, v))
    return out


def at(curve, t):
    i = min(len(curve) - 1, max(0, int(t / 0.5)))
    return curve[i][1], curve[i][2]


OPEN = run(0.0, 0.0, 1.0, 1500)   # the stack flight 0 → 1 from rest


def pieces(log):
    slow = log.get('slow', 1)
    flip = min(x['t'] for x in log['samples'] if x['k'] == 'flip') / slow
    by = {}
    for x in log['samples']:
        if x['k'] == 'flip': continue
        by.setdefault(x['k'], {})[round(x['t'] / slow, 3)] = x   # one sample per frame (the last one drawn)
    return flip, {k: sorted(v.items()) for k, v in by.items()}


def check(flip, s):
    t = [a for a, _ in s]
    p = [(b['x'], b['y'], b['w'], b['h']) for _, b in s]
    o = [b.get('o', 1) for _, b in s]
    pre = [i for i in range(len(s)) if t[i] <= flip]
    if len(s) < 3 or not pre or max(o) == 0: return None   # never seen (a piece neither form shows)
    i0 = pre[-1]
    d = [a - b for a, b in zip(p[i0], p[0])]; n = math.sqrt(sum(v * v for v in d))
    steps = [max(abs(a - b) for a, b in zip(p[i], p[i - 1])) for i in range(1, len(p))]
    near = [steps[i - 1] for i in range(1, len(p)) if abs(t[i] - flip) <= 3 * FRAME]
    res = {'maxStep': max(steps), 'stepNearFlip': max(near) if near else 0.0}
    if n > 0.3:
        u = [v / n for v in d]; line = [sum((a - b) * c for a, b, c in zip(q, p[0], u)) for q in p]; unit = 'pt'
    elif abs(o[i0] - o[0]) > 0.01:
        line = [v - o[0] for v in o]; unit = 'o'
    else:
        res['moving'] = False
        res['drift'] = max(max(abs(a - b) for a, b in zip(q, p[0])) for q in p)
        return res
    res['moving'] = True; res['unit'] = unit
    # the open flight before the flip: line(t) = D · OPEN(t − t0); fit t0 (1 ms grid) and D
    best = None
    for t0 in range(0, int(flip) + 1):
        f = [at(OPEN, t[i] - t0)[0] if t[i] > t0 else 0.0 for i in pre]
        ff = sum(v * v for v in f)
        if ff <= 0: continue
        D = sum(a * line[i] for a, i in zip(f, pre)) / ff
        e = max(abs(D * a - line[i]) for a, i in zip(f, pre))
        if best is None or e < best[0]: best = (e, t0, D)
    _, t0, D = best
    post = [i for i in range(len(s)) if t[i] > flip]

    def model(tau):
        # the old flight goes on until flip + tau, then the spring turns from there back to 0
        x, v = at(OPEN, flip + tau - t0)
        back = run(x, v, 0.0, 1500)
        return [D * (at(OPEN, t[i] - t0)[0] if t[i] - flip <= tau else at(back, t[i] - flip - tau)[0]) for i in post]

    fits = []
    for tau in range(0, 251, 1):
        m = model(tau); fits.append((max(abs(a - line[i]) for a, i in zip(m, post)), tau))
    res['hold'] = min(fits)[1]
    m0 = model(0); res['err'] = max(abs(a - line[i]) for a, i in zip(m0, post))
    res['t0'] = t0; res['span'] = D
    return res


def main():
    a = sys.argv[1:]
    only = None
    if '--keys' in a:
        i = a.index('--keys'); only = re.compile(a[i + 1]); del a[i:i + 2]
    for path in a:
        log = json.load(open(path))
        flip, by = pieces(log)
        print('%s: flip at %.0f ms (slow %g)\n' % (os.path.basename(path), flip, log.get('slow', 1)))
        print('| piece | started (ms) | hold before turning (ms) | max gap to an at-once turn | max step near flip / in flight (pt) |')
        print('|---|---|---|---|---|')
        worst = {'hold': 0, 'err': 0.0, 'jump': 0.0}
        for k, s in sorted(by.items()):
            if only and not only.search(k): continue
            r = check(flip, s)
            if not r: continue
            if r['moving']:
                worst['hold'] = max(worst['hold'], r['hold'])
                if r['unit'] == 'pt': worst['err'] = max(worst['err'], r['err'])
                worst['jump'] = max(worst['jump'], max(0.0, r['stepNearFlip'] - r['maxStep']))
                print('| %s | %d | %d | %.2f %s | %.2f / %.2f |' % (k, r['t0'], r['hold'], r['err'], r['unit'], r['stepNearFlip'], r['maxStep']))
            else:
                print('| %s | at rest (drift %.2f pt) | – | – | %.2f / %.2f |' % (k, r['drift'], r['stepNearFlip'], r['maxStep']))
        print('\nworst hold before turning: %d ms (%.2f frames); worst gap to an at-once turn: %.2f pt; '
              'largest step near the flip beyond the flight\'s own: %.2f pt\n' % (worst['hold'], worst['hold'] / FRAME, worst['err'], worst['jump']))


if __name__ == '__main__':
    main()
