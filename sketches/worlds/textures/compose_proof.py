from PIL import Image
import numpy as np
T = '/home/user/offload/sketches/worlds/textures/'
W, H = 780, 1688


def mask(name, box):
    g = Image.open(T + name).convert('L')
    a = np.asarray(g, dtype=np.float32) / 255
    lo, hi = np.percentile(a, 1), np.percentile(a, 92)
    a = np.clip((a - lo) / (hi - lo), 0, 1)
    im = Image.fromarray((a * 255).astype('uint8')).crop(box)
    w, h = im.size
    th = int(round(w / (W / H)))
    if th > h:
        c = Image.new('L', (w, th), 255)
        c.paste(im, (0, 0))
        im = c
    elif th < h:
        im = im.crop((0, 0, w, th))
    im = im.resize((W, H), Image.LANCZOS)
    return np.asarray(im, dtype=np.float32) / 255


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32) / 255


def comp(m, lit_top, lit_bot, shadow, strength, sun, out):
    y = np.linspace(0, 1, H)[:, None, None]
    lit = hexc(lit_top) * (1 - y) + hexc(lit_bot) * y
    lit = np.broadcast_to(lit, (H, W, 3)).copy()
    x = np.linspace(0, 1, W)[None, :, None]
    lit *= (1.08 - 0.25 * x)
    sh = hexc(shadow)[None, None, :] * np.ones((H, W, 1)) * (1 - 0.55 * y)
    mm = m[:, :, None]
    k = 1 - strength * (1 - mm)
    img = lit * k + sh * (1 - k)
    img += hexc(sun)[None, None, :] * 0.10 * mm * (1 - y) ** 1.5
    img = np.clip(img, 0, 1)
    Image.fromarray((img * 255).astype('uint8')).save(T + 'bg_' + out + '.jpg', quality=92)
    Image.fromarray((m * 255).astype('uint8')).save(T + 'mask_' + out + '.png')


ms = mask('leaf_sparse_src.png', (0, 0, 560, 1024))
mm = mask('leaf_medium_src.png', (40, 0, 688, 1402))
mf = mask('leaf_full_src.png', (380, 0, 853, 1024))
comp(ms, '#3f6a5a', '#0c211c', '#0a1f1a', 0.62, '#fff2c8', 'sparse')
comp(mm, '#4c7a4a', '#0d2416', '#0b2014', 0.66, '#ffe9a8', 'medium')
comp(mf, '#6a8a44', '#0e2412', '#0a1c10', 0.72, '#ffd98a', 'full')

import os
if os.path.exists(T + 'proof_sparse.png'):
    ims = [Image.open(T + 'proof_%s.png' % n).convert('RGB') for n in ['sparse', 'medium', 'full']]
    w, h = ims[0].size
    s = Image.new('RGB', (w * 3 + 80, h), (8, 8, 8))
    for i, im in enumerate(ims):
        s.paste(im, (i * (w + 40), 0))
    s.save(T + 'proof_sheet.jpg', quality=90)
    print(s.size)
