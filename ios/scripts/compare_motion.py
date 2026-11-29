#!/usr/bin/env python3
"""Compare a native MotionProbe log with the prototype's frame data (docs/native_parity.md §3 "Motion").

    python3 ios/scripts/compare_motion.py LOG.json design/reference/motion/<id>.json KEY:PROP [KEY:PROP ...]

The log's first sample after the trigger is t = 0; both are resampled on the reference's 16.667 ms grid (the native
curve linearly between samples, held at its last value). Per property: the worst deviation over the motion, the
span, and the verdict (within 2 % of the span, or 1 pt), plus settle time (first frame within 0.5 pt of the end).
"""
import json, sys

def main():
    log, ref = json.load(open(sys.argv[1])), json.load(open(sys.argv[2]))
    dt = ref['frameMs']
    for spec in sys.argv[3:]:
        key, prop = spec.rsplit(':', 1)
        rprop, nprop = (prop.split('=') + [None])[:2]   # REF=NATIVE when the native log stores it under another field
        prop = rprop; nprop = nprop or rprop
        r = [(f.get(key) or {}).get(prop) for f in ref["frames"]]
        r = [v for v in r if v is not None]
        s = sorted((x['t'], x[nprop]) for x in log['samples'] if x['k'] == key)
        if not s or not r:
            print('%s %s: no data (native %d, ref %d)' % (key, prop, len(s), len(r))); continue
        # native relative to its own start: the probe starts at the trigger
        def at(t):
            if t <= s[0][0]: return s[0][1]
            for (t0, v0), (t1, v1) in zip(s, s[1:]):
                if t0 <= t <= t1: return v0 + (v1 - v0) * (t - t0) / max(1e-9, t1 - t0)
            return s[-1][1]
        # onset: the first time each curve leaves its start by > 0.5 pt. The native curve is shifted so both start
        # moving together (shape); the shift is reported as the onset latency (responsiveness, judged separately).
        # The probe logs on change only (its first sample may already be moving) and starts at an unknown frame
        # phase. Put the native curve in the reference's frame by the resting end (both end at rest), then find the
        # time shift that aligns the curves best: that shift is reported as latency; the shape is judged at it.
        off = s[-1][1] - r[-1]
        s = [(t, v - off) for t, v in s]
        def curve(lat): return [at(i * dt + lat) if i * dt + lat >= s[0][0] else r[0] for i in range(len(r))]
        lat = min(range(-60, 121), key=lambda L: max(abs(a - b) for a, b in zip(curve(L), r)))
        n = curve(lat)
        dn, dr = [v - r[0] for v in n], [v - r[0] for v in r]
        span = max(abs(v) for v in dr) or 1
        worst = max(abs(a - b) for a, b in zip(dn, dr))
        unit = 'pt' if prop in ('x', 'y', 'w', 'h') else ''
        def settle(c):
            end = c[-1]
            for i in range(len(c)):
                if all(abs(v - end) <= .5 for v in c[i:]): return i
            return len(c)
        ok = worst <= (max(1, .02 * span) if unit else .02 * span) and abs(settle(dn) - settle(dr)) <= 1
        print('%-28s %-2s span %7.2f  worst %6.2f %s (%4.1f %%)  settle native %2d / ref %2d frames  onset latency %3.0f ms  %s'
              % (key, prop, span, worst, unit, 100 * worst / span, settle(dn), settle(dr), lat, 'pass' if ok else 'FAIL'))

if __name__ == '__main__':
    main()
