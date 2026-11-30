#!/usr/bin/env python3
"""The morph acceptance table: every case, both directions, every run in ios/.shots/motion (motion_run.sh -n N).

    python3 ios/scripts/morph_table.py [MOTION_DIR]

Per case and direction: the worst rect error (x, y, w, h) and corner-radius error over the case's moving elements,
through the whole flight, against the recording (or, where there is none, against the prototype's rule: one progress
on the token spring from the native source rect to the native target rect, ios/scripts/synth_motion.py); the lead
element's settle frames native / reference; pass = rect ≤ 3 pt, radius ≤ 2 pt and settle within 2 frames for every
element. Each run is a row; the summary gives the better and the worse run.
"""
import glob, json, os, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import compare_motion as cm

ROOT = os.path.abspath(os.path.join(HERE, '../..'))
REF = os.path.join(ROOT, 'design/reference/motion')
D = 'ios/.shots/motion'

# case → (motion id, reference: 'rec' or 'synth:<spring>', normalised ends?, specs; the first spec leads)
CASES = [
    ('1 row → pop', 'pop', 'rec', False, ['.o-pop-plate:rect', '.o-pop-plate:radius']),
    ('2 strip card → pop', 'popdl', 'synth:pop', False, ['.o-pop-plate:rect', '.o-pop-plate:radius']),
    ('3 work', 'work', 'rec', False, ['[data-k="pin:donem#b"]:rect', '[data-k="pin:donem#b"]:radius',
                                       '[data-k="share:donem"]=>rect:share:donem:rect', '[data-k="share:donem"]=>rect:share:donem:radius',
                                       '[data-k="share:fizik"]=>rect:share:fizik:rect']),
    ('3 work, day plates', 'work', 'synth:stack', False, ['[data-k="pin:donem#c1"]:rect', '[data-k="pin:donem#c1"]:radius',
                                                          '[data-k="pin:donem#c2"]:rect', '[data-k="pin:donem#c2"]:radius']),
    ('4 group', 'group', 'rec', True, ['[data-k="stack:g:Ev"]:rect',
                                       '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(3)=>[data-k="n1"]:rect',
                                       '[data-k="stack:g:Ev"] .o-stack-inner>:nth-child(4)=>[data-k="n2"]:rect',
                                       '[data-k="staj"]=>rect:staj:rect']),
    ('4 group, vs stack rule', 'group', 'synth:stack', False, ['[data-k="stack:g:Ev"]:rect', 'rect:staj:rect']),
    ('5 day line', 'dayline', 'rec', False, ['.o-day:rect', '.o-day>:nth-child(3):rect', '.o-day>:nth-child(7):rect',
                                             '.o-day>:nth-child(10):rect', '.o-day>:nth-child(11):rect', '.o-day>:nth-child(12):rect',
                                             '[data-k="dl"]:y']),
    ('5 day line, vs stack rule', 'dayline', 'synth:stack', False, ['.o-day:rect', '[data-k="dl"]:y']),
    ('6 overview', 'overview', 'synth:pop', False, ['.o-pop-plate:rect', '.o-pop-plate:radius']),
    ('8 group piece → pop', 'poppiece', 'synth:pop', False, ['.o-pop-plate:rect', '.o-pop-plate:radius']),
    ('9 share → pop', 'popshare', 'synth:pop', False, ['.o-pop-plate:rect', '.o-pop-plate:radius']),
    ('7 fixed entries (day line)', 'dayline', 'rec', False, ['.o-day>:nth-child(1):rect', '.o-day>:nth-child(2):rect',
                                                              '.o-day>:nth-child(5):rect', '.o-day>:nth-child(6):rect']),
]
# group close also judges the first row's pieces (open: the recording draws them full width, a prototype glitch)
EXTRA = {('4 group', 'close'): ['[data-k="dus"]:rect', '[data-k="masa"]:rect']}


def synth(spring, log, key, out):
    subprocess.run([sys.executable, os.path.join(HERE, 'synth_motion.py'), spring, key, '-', '-', out, '--from-log', log],
                   check=True, cwd=ROOT, stdout=subprocess.DEVNULL)
    return json.load(open(out))


def main():
    mdir = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, D)
    rows = []
    print('| case | direction | run | max rect error (pt) | max radius error (pt) | settle native/ref (frames) | pass |')
    print('|---|---|---|---|---|---|---|')
    for name, mid, ref, norm, specs in CASES:
        for d in ('open', 'close'):
            for log_path in sorted(glob.glob(os.path.join(mdir, '%s.%s.*.json' % (mid, d)))):
                run = log_path.rsplit('.', 2)[-2]
                log = json.load(open(log_path))
                clock = 'motion' if any((x.get('m') or 0) > 0 for x in log['samples']) else 'wall'
                cm.NORM = norm
                rect = rad = 0.0; ok = True; lead = None; missing = []
                for spec in specs + EXTRA.get((name, d), []):
                    if ref == 'rec':
                        r = json.load(open(os.path.join(REF, '%s.%s.json' % (mid, d))))
                    else:
                        key = spec.rsplit(':', 1)[0].split('=>')[-1]
                        r = synth(ref.split(':')[1], log_path, key, os.path.join(mdir, 'synth', '%s.%s.%s.json' % (mid, d, run)))
                        spec = key + ':' + spec.rsplit(':', 1)[1]
                    c = cm.compare(log, r, spec, clock)
                    if 'missing' in c: missing.append(spec); ok = False; continue
                    if c['kind'] == 'radius': rad = max(rad, c['worst'])
                    else: rect = max(rect, c['worst'])
                    ok = ok and c['ok']
                    if lead is None: lead = c['settle']
                rows.append((name, d, run, rect, rad, lead, ok))
                print('| %s | %s | %s | %.2f | %.2f | %s | %s |' % (name, d, run, rect, rad, '%d/%d' % lead if lead else '-',
                                                               ('pass' if ok else 'FAIL') + (' (no data: %s)' % ', '.join(missing) if missing else '')))
    print('\nclock: motion clock (fixed 60 Hz steps) for the driver-driven pops and overview; wall clock (display frame time) for SwiftUI-animated work, group, day line.')


if __name__ == '__main__':
    os.makedirs(os.path.join(ROOT, D, 'synth'), exist_ok=True)
    main()
