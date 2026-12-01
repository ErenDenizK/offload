#!/usr/bin/env python3
"""Round 8 (wood): builds the leaf-shadow textures the page loads, from his three photographs (leaf_*_src.png).

Every texture is a colourless mask: white = sun reaches the ground, dark = leaf shadow. Colour comes from the
world's tokens on the page. The layer region is a 430 x 892 pt rectangle at (-20, -24) of the 390 x 844 pt
phone (20 pt of margin all round, so a swaying layer never shows an edge).

  w8_canopy.jpg       the dense canopy (mid depth): leaf_full_src rotated 90 deg clockwise and mirrored (its
                      dense base top left), 0.55 pt per source px (its leaves are 90-110 px: 50-60 pt),
                      mirrored 60 px at top and bottom to reach the height; 1.25 px/pt
  w8_canopy_rank.png  when each LEAF CELL of the canopy appears along fullness (0 first, 1 last): cells are a
                      watershed of the shadow (seeds at leaves' dark cores, borders on lit plaster or along an
                      overlapping leaf's edge), so a leaf appears whole; a cell's rank is 60 % its own random,
                      40 % a slow field (~150 pt); histogram-equalised, so a threshold f shows a fraction f of
                      the canopy. Nested by construction: the canopy at any fullness contains every lower one
  w8_near.jpg         near, crisp sprays: leaf_sparse_src's twig and leaf_medium_src's crisp spray, both mirrored
                      (so they also enter from the right), their soft background leaves removed by a tone curve;
                      0.5 / 0.6 pt per px; 1.5 px/pt
  w8_near_rank.png    one rank per spray (the twig 0: always there; the spray .45)
  w8_far.jpg          the far canopy: leaf_full_src, another part, mirrored, 1.35 x larger, blurred (sigma 7 pt):
                      soft shade without a single readable leaf; 0.5 px/pt
  w8_far_rank.png     its reveal order (noise only)
  w8_grain.jpg        the plaster grain of the photographs (a lit, empty part of leaf_sparse_src, high-passed),
                      256 px, mirror-tiled on the page so the tile has no seam
Run: python3 sketches/worlds/textures/compose_round8.py [preview]
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

T = os.path.dirname(os.path.abspath(__file__))
RW, RH = 430, 892            # layer region in pt
rng = np.random.default_rng(8)


def gray(name):
    return np.asarray(Image.open(os.path.join(T, name)).convert('L'), dtype=np.float32) / 255


def resize(a, w, h):
    return np.asarray(Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8)).resize((w, h), Image.LANCZOS), dtype=np.float32) / 255


def blur(a, s):
    im = Image.fromarray(np.clip(a * 255, 0, 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(s)), dtype=np.float32) / 255


def blurf(a, s):
    """float blur (keeps precision for rank fields)"""
    lo, hi = a.min(), a.max()
    return blur((a - lo) / (hi - lo + 1e-9), s) * (hi - lo) + lo


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0, 1)
    return t * t * (3 - 2 * t)


def equalise(r):
    o = np.argsort(r, axis=None)
    out = np.empty(r.size, np.float32)
    out[o] = np.linspace(0, 1, r.size)
    return out.reshape(r.shape)


def save(a, name, q=None):
    im = Image.fromarray(np.clip(a * 255 + .5, 0, 255).astype(np.uint8))
    p = os.path.join(T, name)
    if q:
        im.save(p, quality=q, optimize=True, progressive=True)
    else:
        im.save(p, optimize=True)
    return os.path.getsize(p)


def noise(h, w, s):
    return blurf(rng.standard_normal((h, w)).astype(np.float32), s)


sizes = {}

# ---------- canopy (mid): the dense photograph ----------
full = np.rot90(gray('leaf_full_src.png'), -1)[:, ::-1]  # 1536 x 1024 (h x w): rotated, then mirrored: the canopy's
#                                                         dense base top left, so the near twig (top right) falls on light
full = np.pad(full, ((60, 60), (0, 0)), mode='reflect')
sc = .55                                                 # pt per source px
cw, ch = int(RW / sc), int(RH / sc)                      # 782 x 1622 source px
x0 = 0                                                   # the dense side
y0 = (full.shape[0] - ch) // 2
c = full[y0:y0 + ch, x0:x0 + cw]
CW, CH = int(RW * 1.25), int(RH * 1.25)
c = resize(c, CW, CH)
# transmission: the lit plaster (~.87) is 1, a single leaf's shadow (~.41) about .2, overlaps (~.3) 0: the layering
# of leaves stays readable inside the shade; the grain stays
canopy = np.clip((c - .3) / (.87 - .3), 0, 1)
sizes['w8_canopy.jpg'] = save(canopy, 'w8_canopy.jpg', 84)

# rank: one value per LEAF CELL, so a leaf appears whole, never cut. Cells are a watershed of the shadow at half
# resolution: seeds at the dark cores of leaves (local minima of the lightly blurred mask, at least ~16 pt apart),
# flooded in order of brightness, so two cells meet on lit plaster or along the edge of an overlapping leaf. A cell's
# rank: 60 % its own random, 40 % a slow field (blobs of ~150 pt), so leaves come in scattered over the whole wall
# but gather a little, as a branch filling in. The page scales the map up 2x (bilinear): edges fall in light.
import heapq
rh, rw = CH // 2, CW // 2
el = resize(blur(canopy, 2.5), rw, rh)
el = el + .03 * blurf(rng.standard_normal((rh, rw)).astype(np.float32), 3) / .1   # breaks flat ties: curved, not straight, borders
el = np.clip(el, 0, 1)
mn = np.asarray(Image.fromarray((el * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(15)), dtype=np.float32) / 255
seeds = np.argwhere((np.floor(el * 255) / 255 <= mn + 1e-6) & (el < .35))
seeds = seeds[np.argsort(el[seeds[:, 0], seeds[:, 1]])]   # darkest first
occ = np.zeros((rh // 10 + 1, rw // 10 + 1), bool)          # at most one seed per 10 x 10 px (16 pt) block
lab = -np.ones((rh, rw), np.int32)
hq = []
keep = []
for (y, x) in seeds:   # one seed per plateau (the first wins)
    if lab[y, x] < 0 and not occ[y // 10, x // 10]:
        occ[y // 10, x // 10] = True
        lab[y, x] = len(keep); keep.append((y, x)); heapq.heappush(hq, (float(el[y, x]), int(y), int(x)))
while hq:
    v, y, x = heapq.heappop(hq)
    L = lab[y, x]
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        yy_, xx_ = y + dy, x + dx
        if 0 <= yy_ < rh and 0 <= xx_ < rw and lab[yy_, xx_] < 0:
            lab[yy_, xx_] = L
            heapq.heappush(hq, (max(v, float(el[yy_, xx_])), yy_, xx_))
n = len(keep)
field = equalise(noise(rh, rw, 28))
own = rng.random(n).astype(np.float32)
cy = np.array([k[0] for k in keep]); cx = np.array([k[1] for k in keep])
cell = .6 * own + .4 * field[cy, cx]
cell = equalise(cell)
canopy_rank = cell[lab]
# a 5 px median removes slivers (thin cell intrusions that would fade in as ticks)
canopy_rank = np.asarray(Image.fromarray((canopy_rank * 255).astype(np.uint8)).filter(ImageFilter.MedianFilter(5)), dtype=np.float32) / 255
print('canopy cells', n)
sizes['w8_canopy_rank.png'] = save(canopy_rank, 'w8_canopy_rank.png')

# ---------- near: crisp sprays from the sparse and medium photographs ----------
NW, NH = int(RW * 1.5), int(RH * 1.5)
near = np.ones((NH, NW), np.float32)
nrank = np.ones((NH, NW), np.float32)   # 1 = never (no spray here)


def place(src, box, scale, at, rank, curve):
    """put a mirrored crop of a source at `at` (pt, in the region), scaled to `scale` pt per source px"""
    a = src[box[1]:box[3], box[0]:box[2]][:, ::-1]
    a = curve(a)
    w, h = int(a.shape[1] * scale * 1.5), int(a.shape[0] * scale * 1.5)
    a = resize(a, w, h)
    X, Y = int(at[0] * 1.5), int(at[1] * 1.5)
    xa, ya, xb, yb = max(0, X), max(0, Y), min(NW, X + w), min(NH, Y + h)
    piece = a[ya - Y:yb - Y, xa - X:xb - X]
    near[ya:yb, xa:xb] = np.minimum(near[ya:yb, xa:xb], piece)
    m = piece < .8
    sub = nrank[ya:yb, xa:xb]
    sub[m] = np.minimum(sub[m], rank)


sp = gray('leaf_sparse_src.png')
md = gray('leaf_medium_src.png')
# the twig: crisp shadows ~.42, the plaster ~.86 -> 0 .. 1; soft halo kept as penumbra
crisp = lambda lo, hi: (lambda a: np.clip((a - lo) / (hi - lo), 0, 1))
# the sparse twig enters from the top right (mirrored), reaching down-left over the top of the screen
place(sp, (0, 0, 620, 560), .5, (RW - 310 + 8, -18), 0., crisp(.40, .84))
# the medium spray: only its crisp leaves (the soft ones, ~.5-.7, go to white with this curve); its photo edge at the
# top lies above the region and its cut (source x = 300) beyond the right edge, so no leaf is cut on screen
place(md, (300, 0, 1122, 1000), .58, (-50, -40), .45, crisp(.36, .5))
sizes['w8_near.jpg'] = save(near, 'w8_near.jpg', 84)
# rank, dilated so the whole soft edge of a spray turns with it, at 1/4 resolution
nr = Image.fromarray((nrank * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(9))
nr = np.asarray(nr.resize((NW // 4, NH // 4), Image.BILINEAR), dtype=np.float32) / 255
sizes['w8_near_rank.png'] = save(nr, 'w8_near_rank.png')

# ---------- far: soft, larger, another part of the canopy ----------
FW_, FH_ = int(RW * .5), int(RH * .5)
fsrc = np.rot90(gray('leaf_full_src.png'), -1)[:, ::-1]                 # mirrored: another branch
fs = .55 * 1.35
fw, fh = int(RW / fs), int(RH / fs)
f = fsrc[(fsrc.shape[0] - fh) // 2:(fsrc.shape[0] - fh) // 2 + fh, 0:fw]
f = resize(f, FW_, FH_)
f = blur(f, 7 * .5)
far = np.clip((f - .36) / (.8 - .36), 0, 1)
sizes['w8_far.jpg'] = save(far, 'w8_far.jpg', 82)
fy, fx = np.mgrid[0:FH_ // 4, 0:FW_ // 4].astype(np.float32)
frank = equalise(equalise(noise(FH_ // 4, FW_ // 4, 3.5)) + .35 * equalise(np.hypot(fx - FW_ // 4, fy)))
sizes['w8_far_rank.png'] = save(frank, 'w8_far_rank.png')

# ---------- grain: the plaster of the photographs ----------
g = sp[600:728, 900:1028]
hp = g - blur(g, 6)
q = np.clip(1 + hp * 2.2 - .02, .78, 1)
grain = np.vstack([np.hstack([q, q[:, ::-1]]), np.hstack([q[::-1], q[::-1, ::-1]])])   # 256 px, mirrored: seamless
sizes['w8_grain.jpg'] = save(grain, 'w8_grain.jpg', 86)

for k, v in sizes.items():
    print(f'{k:22s} {v:7d} B')
print('total', sum(sizes.values()), 'B')

if 'preview' in sys.argv:
    out = os.path.join(T, '..', 'shots_round8')
    os.makedirs(out, exist_ok=True)
    # reveal the way the page does: screen(mask, clamp((rank - f) / w + .5)) = 1 - (1 - mask) x opacity
    def up(a, w, h):
        return np.asarray(Image.fromarray(a.astype(np.float32), 'F').resize((w, h), Image.BILINEAR))

    def reveal(m, rk, fval, w=.12):
        R = up(rk, m.shape[1], m.shape[0])
        return 1 - (1 - m) * (1 - np.clip((R - fval) / w + .5, 0, 1))
    tiles = []
    for fv in (.45, .6, .75, .9, 1.1):
        a = reveal(canopy, canopy_rank, fv)
        n = resize(reveal(near, nr, fv - .1), CW, CH)
        tiles.append(resize(a * n, CW // 2, CH // 2))
    Image.fromarray((np.hstack(tiles) * 255).astype(np.uint8)).save(os.path.join(out, 'mask_preview.jpg'), quality=85)
