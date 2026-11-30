#!/usr/bin/env python3
"""Checks a reflow probe (reflow_probe.sh): after a pop outcome that moves a row, no visible row jumps.

Per display frame it reads the sharp home's scroll ("scroll:sharp"), the blurred copy's ("scroll:blurred"), the rows
("rect:<id>", window coordinates) and the carried copy (".o-carried"). It reports
  - the largest frame-to-frame scroll step, against the largest step of the `stack` spring over the same distance;
  - the largest gap between the sharp and the blurred scroll (they must stay in step);
  - per row, its largest frame-to-frame move (layout moves only: SwiftUI animates the rows' own re-lay in
    presentation, which the probe does not see; what it sees is the scroll moving them).
Usage: reflow_check.py motion_reflow.json [--slow k]
"""
import json, math, sys
from collections import defaultdict

STACK = (223.8006, 28.7231)  # Tokens.Motion.stack (stiffness, damping), mass 1


def spring_max_step(distance, k, c, dt=1 / 60):
    x, v, best = distance, 0.0, 0.0
    for _ in range(600):
        prev = x
        for _ in range(10):  # sub-steps
            a = -k * x - c * v
            v += a * dt / 10
            x += v * dt / 10
        best = max(best, abs(x - prev))
    return best


def main():
    path = sys.argv[1]
    d = json.load(open(path))
    slow = d.get("slow", 1) or 1
    by = defaultdict(list)
    for s in d["samples"]:
        by[s["k"]].append(s)
    for k in by:
        # one frame can lay out more than once (scroll, then the floor): what is drawn is the frame's last value
        # (samples less than 0.75 frame apart belong to one frame: the probe's stamp can land on either side)
        out = []
        for s in sorted(by[k], key=lambda s: s["t"]):
            if out and s["t"] - out[-1]["t"] < 12.5:
                out[-1] = dict(s, t=out[-1]["t"])
            else:
                out.append(s)
        by[k] = out
    sharp = by.get("scroll:sharp", [])
    blurred = by.get("scroll:blurred", [])
    if not sharp:
        print("no scroll samples (the scroll did not move during the run)")
    ys = [s["y"] for s in sharp]
    # a step over a frame gap the loaded simulator dropped is spread over the frames it spans (per 60 Hz frame)
    def per_frame(ss):
        return [abs(b["y"] - a["y"]) / max(1, round((b["t"] - a["t"]) / (1000 / 60))) for a, b in zip(ss, ss[1:])]
    steps = per_frame(sharp)
    dist = (max(ys) - min(ys)) if ys else 0
    limit = spring_max_step(dist, STACK[0] / slow ** 2, STACK[1] / slow) if dist else 0
    print(f"scroll: {len(ys)} frames, moved {dist:.1f} pt, largest step per 60 Hz frame {max(steps, default=0):.2f} pt "
          f"(stack spring's own largest step over {dist:.1f} pt at 60 Hz, slowed {slow}x: {limit:.2f} pt)")
    # sharp vs blurred: every value the blurred copy draws must be one the sharp copy drew (same frame or, when the
    # blurred copy's redraw lands a frame later, the previous one)
    gap, late = 0.0, 0
    if blurred:
        svals = [x["y"] for x in sharp]
        for b in blurred:
            near = min((abs(b["y"] - v) for v in svals), default=0)
            gap = max(gap, near)
        for x in sharp:
            same = [b for b in blurred if abs(b["t"] - x["t"]) < 12.5]
            if same and all(abs(b["y"] - x["y"]) > 0.01 for b in same):
                late += 1
        print(f"blurred copy: {len(blurred)} frames, largest distance to a sharp value {gap:.2f} pt, "
              f"one frame late on {late} of {len(sharp)} scroll frames")
    else:
        print("blurred copy: no samples")
    worst = 0.0
    for k, ss in sorted(by.items()):
        if not (k.startswith("rect:") or k == ".o-carried"):
            continue
        ys = [s["y"] for s in ss]
        st = per_frame(ss)
        m = max(st, default=0)
        worst = max(worst, m) if k.startswith("rect:") else worst
        print(f"  {k}: {len(ys)} frames, y {ys[0]:.1f} → {ys[-1]:.1f}, largest step {m:.2f} pt")
    ok = (max(steps, default=0) <= limit + 0.5) and gap <= 1.0
    print("PASS" if ok else "FAIL", f"(rows' largest step {worst:.2f} pt)")


if __name__ == "__main__":
    main()
