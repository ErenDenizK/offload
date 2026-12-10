#!/usr/bin/env python3
"""The contrast study's table (docs/handoff/access_type_contrast_2026-12-10.md, part 1).

Reads what ContrastStudyUITests wrote (per screen: a screenshot, every text element's label and frame, the
world's tones as drawn) and measures each text as drawn: its colour is the strongest pixel inside its frame (the
glyph cores), its ground is sampled in a ring just outside the frame (the grounds are textured: darkest and
lightest). Each text is given the nearest tone (fg, fg2, fg3, fg4) or "other" when it is none of them.

Usage: contrast_table.py <folder> > ios/reports/contrast_2026-12.md
Needs Pillow (python3 -m pip install pillow) — Apple's python3 on this Mac has it.
"""
import json, sys, os, glob
from collections import defaultdict
from PIL import Image


def lum(c):
    def ch(v):
        v = v / 255
        return v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(x) for x in c[:3])
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def ratio(a, b):
    la, lb = lum(a), lum(b)
    hi, lo = max(la, lb), min(la, lb)
    return (hi + 0.05) / (lo + 0.05)


def hexc(c):
    return "#%02x%02x%02x" % tuple(int(x) for x in c[:3])


def parse_palette(s):
    out = {}
    for part in s.split():
        k, v = part.split("=")
        out[k] = tuple(int(v[i:i + 2], 16) for i in (0, 2, 4))
    return out


def measure(img, it, scale):
    W, H = img.size
    x0, y0 = int(it["x"] * scale), int(it["y"] * scale)
    x1, y1 = int((it["x"] + it["w"]) * scale), int((it["y"] + it["h"]) * scale)
    x0, y0, x1, y1 = max(0, x0), max(0, y0), min(W, x1), min(H, y1)
    if x1 - x0 < 3 or y1 - y0 < 3:
        return None
    px = img.load()
    # The ground: a ring 1 to 3 pt outside the frame.
    ring = []
    for d in range(int(1 * scale), int(3 * scale)):
        for x in range(max(0, x0 - d), min(W, x1 + d), 2):
            for y in (y0 - d, y1 + d):
                if 0 <= y < H: ring.append(px[x, y][:3])
        for y in range(max(0, y0 - d), min(H, y1 + d), 2):
            for x in (x0 - d, x1 + d):
                if 0 <= x < W: ring.append(px[x, y][:3])
    if not ring:
        return None
    ring.sort(key=lum)
    mid = ring[len(ring) // 2]
    # The text: the pixels farthest from the ground's middle, in the direction away from it (glyph cores).
    inside = [px[x, y][:3] for x in range(x0, x1) for y in range(y0, y1)]
    lm = lum(mid)
    away = sorted(inside, key=lambda c: -abs(lum(c) - lm))
    core = away[:max(3, len(away) // 50)]   # the strongest 2 %
    text = tuple(sorted(c[i] for c in core)[len(core) // 2] for i in range(3))
    # The ground without a neighbour's glyphs: ring pixels nearer the ring's middle than the text (in luminance).
    lt = lum(text)
    ground = [c for c in ring if abs(lum(c) - lm) < abs(lum(c) - lt)] or ring
    n = len(ground)
    dark, light = ground[int(n * 0.05)], ground[max(0, int(n * 0.95) - 1)]
    return text, dark, light


def main(folder):
    rows = []   # (world, screen, label, h, text, dark, light, tone)
    for jf in sorted(glob.glob(os.path.join(folder, "*.json"))):
        name = os.path.basename(jf)[:-5]
        world, screen = name.split("_", 1)
        d = json.load(open(jf))
        pal = parse_palette(d["palette"]) if d["palette"] else {}
        img = Image.open(jf[:-5] + ".png").convert("RGB")
        scale = img.size[0] / 402.0
        texts = [i for i in d["items"] if i["kind"] != str(9)]   # 9 = button
        buttons = [i for i in d["items"] if i["kind"] == str(9)]
        def inside(b):
            return any(t["x"] >= b["x"] - 1 and t["y"] >= b["y"] - 1 and t["x"] + t["w"] <= b["x"] + b["w"] + 1
                       and t["y"] + t["h"] <= b["y"] + b["h"] + 1 for t in texts)
        items = texts + [b for b in buttons if not inside(b) and b["h"] <= 60]
        # On screen only; over the home (overview, settings, stage) the blurred home is still in XCUI's tree: drop
        # what the home itself shows at the same place.
        items = [i for i in items if i["x"] >= 0 and i["y"] >= 0 and i["x"] + i["w"] <= 403 and i["y"] + i["h"] <= 875]
        if screen != "home":
            hf = os.path.join(folder, f"{world}_home.json")
            home = {(i["label"], round(i["x"]), round(i["y"])) for i in json.load(open(hf))["items"]} if os.path.exists(hf) else set()
            items = [i for i in items if (i["label"], round(i["x"]), round(i["y"])) not in home]
        items = [i for i in items if i["label"] not in ("İleri", "Forward")]   # the rows' chevron, an image
        seen = set()
        for it in items:
            key = (it["label"], round(it["x"]), round(it["y"]))
            if key in seen: continue
            seen.add(key)
            m = measure(img, it, scale)
            if not m: continue
            text, dark, light = m
            tones = {k: v for k, v in pal.items() if k.startswith("fg")}
            tone, dist = "other", 1e9
            for k, v in tones.items():
                dd = sum((a - b) ** 2 for a, b in zip(text, v)) ** 0.5
                if dd < dist: tone, dist = k, dd
            if dist > 24: tone = "other"
            rows.append((world, screen, it["label"].replace("\n", " ").replace("|", "/"), it["h"], text, dark, light, tone, pal))
    # In the tree but not drawn (opacity 0, under another layer): no pixel inside differs from the ground.
    unseen = [r for r in rows if max(ratio(r[4], r[5]), ratio(r[4], r[6])) < 1.3]
    rows = [r for r in rows if r not in unseen]
    worlds = sorted({r[0] for r in rows})
    print("# Contrast as drawn, per world (2026-12-10)\n")
    print("Measured from simulator screenshots (iPhone 17 Pro simulator, still light, the light sample day, Turkish) by")
    print("`ios/scripts/contrast_table.py` from `ContrastStudyUITests`. No colour was changed. Text colour: the glyph cores")
    print("inside each text's frame; ground: a ring 1 to 3 pt outside it, darkest and lightest (5th and 95th percentile).")
    print("Ratios are WCAG 2 contrast ratios; \"worst\" is the text against its lightest-near ground for light text.")
    print("Line height in pt stands in for the size (the roles' sizes are in Tokens.Text). Tone: the nearest of the")
    print("world's fg, fg2, fg3, fg4 as drawn (within 24 RGB units), else \"other\" (area words, accents, mixed tones).\n")
    for w in worlds:
        wr = [r for r in rows if r[0] == w]
        pal = wr[0][8]
        print(f"## {w}\n")
        print("Tones as drawn: " + ", ".join(f"{k} {hexc(v)}" for k, v in pal.items()) + "\n")
        print("### By tone\n")
        print("| Tone | Text as drawn | Darkest ground | Lightest ground | Worst ratio | Best ratio | Line heights (pt) | Under 4.5 | Under 3 | Count |")
        print("|---|---|---|---|---|---|---|---|---|---|")
        by = defaultdict(list)
        for r in wr: by[r[7]].append(r)
        for tone in ["fg", "fg2", "fg3", "fg4", "other"]:
            if tone not in by: continue
            g = by[tone]
            worst = [min(ratio(r[4], r[5]), ratio(r[4], r[6])) for r in g]
            best = [max(ratio(r[4], r[5]), ratio(r[4], r[6])) for r in g]
            darkest = min((r[5] for r in g), key=lum); lightest = max((r[6] for r in g), key=lum)
            hs = sorted({round(r[3]) for r in g})
            texthex = hexc(pal[tone]) if tone in pal else "mixed"
            print(f"| {tone} | {texthex} | {hexc(darkest)} | {hexc(lightest)} | {min(worst):.2f} | {max(best):.2f} | {', '.join(map(str, hs))} | "
                  f"{sum(1 for x in worst if x < 4.5)} | {sum(1 for x in worst if x < 3)} | {len(g)} |")
        print("\n### Every text\n")
        print("| Screen | Text | Tone | Drawn | Ground dark / light | Worst | Line h |")
        print("|---|---|---|---|---|---|---|")
        for r in sorted(wr, key=lambda r: (r[1], min(ratio(r[4], r[5]), ratio(r[4], r[6])))):
            wv = min(ratio(r[4], r[5]), ratio(r[4], r[6]))
            label = r[2] if len(r[2]) <= 48 else r[2][:45] + "…"
            flag = " **<3**" if wv < 3 else (" *<4.5*" if wv < 4.5 else "")
            print(f"| {r[1]} | {label} | {r[7]} | {hexc(r[4])} | {hexc(r[5])} / {hexc(r[6])} | {wv:.2f}{flag} | {r[3]:.0f} |")
        print()
        u = [r for r in unseen if r[0] == w]
        if u:
            print("### In the tree, not drawn\n")
            print("Best ratio under 1.3: nothing of the text shows on the ground (opacity 0, a closed stack's hidden copy,")
            print("a layer under another). Left out of the tables above; VoiceOver still finds them.\n")
            print(", ".join(sorted({f"{r[1]}: {r[2][:40]}" for r in u})) + "\n")


if __name__ == "__main__":
    main(sys.argv[1])
