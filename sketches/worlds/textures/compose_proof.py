# Still proof for the wood world: his leaf-shadow photographs as colourless shadow masks on green ground.
# Second pass (after T93): dense, as dark as stone and water, calmer behind the header, natural leaf scale.
# Run: python3 compose_proof.py && node shoot_proof.js && python3 compose_proof.py   (the last run builds the sheet)
import os
from PIL import Image, ImageFilter
import numpy as np

T = os.path.dirname(os.path.abspath(__file__)) + '/'
W, H = 780, 1688            # a 390 x 844 phone at 2x


def norm(name, rotate=False):
    g = Image.open(T + name).convert('L')
    if rotate:
        g = g.transpose(Image.ROTATE_270)
    a = np.asarray(g, dtype=np.float32) / 255
    lo, hi = np.percentile(a, 1), np.percentile(a, 92)
    return Image.fromarray((np.clip((a - lo) / (hi - lo), 0, 1) * 255).astype('uint8'))


def cover(im, scale, ox=0.0, oy=0.0):
    """Scale the mask, then cut a W x H window; wall (white) fills what is missing."""
    w, h = im.size
    im = im.resize((int(w * scale), int(h * scale)), Image.LANCZOS)
    c = Image.new('L', (W, H), 255)
    c.paste(im, (-int(ox * max(0, im.size[0] - W)), -int(oy * max(0, im.size[1] - H))))
    return np.asarray(c, dtype=np.float32) / 255


def hexc(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32) / 255


def calm(m, y0, y1, amount):
    """Lower the shadow/light contrast in the band where the header's text sits (soft edges, no box)."""
    y = np.linspace(0, 1, H)[:, None]
    edge = 0.06
    band = np.clip((y - y0) / edge, 0, 1) * np.clip((y1 - y) / edge, 0, 1)
    soft = np.asarray(Image.fromarray((m * 255).astype('uint8')).filter(ImageFilter.GaussianBlur(26)), dtype=np.float32) / 255
    k = amount * band
    return m * (1 - k) + (0.35 * soft + 0.2) * k


def comp(m, lit_top, lit_bot, shadow, strength, sun, sun_k, out):
    y = np.linspace(0, 1, H)[:, None, None]
    x = np.linspace(0, 1, W)[None, :, None]
    lit = hexc(lit_top) * (1 - y) ** 1.4 + hexc(lit_bot) * (1 - (1 - y) ** 1.4)
    lit = np.broadcast_to(lit, (H, W, 3)).copy() * (1.06 - 0.22 * x)
    sh = hexc(shadow)[None, None, :] * np.ones((H, W, 1)) * (1 - 0.5 * y)
    mm = m[:, :, None]
    k = 1 - strength * (1 - mm)
    img = lit * k + sh * (1 - k)
    img += hexc(sun)[None, None, :] * sun_k * mm ** 2 * (1 - y) ** 2
    img = np.clip(img, 0, 1)
    Image.fromarray((img * 255).astype('uint8')).save(T + 'bg_' + out + '.jpg', quality=92)
    Image.fromarray((m * 255).astype('uint8')).save(T + 'mask_' + out + '.png')


medium = norm('leaf_medium_src.png')            # 1122 x 1402, crisp branch from the upper left
full = norm('leaf_full_src.png', rotate=True)   # 1024 x 1536 after rotation: the dense canopy

m_branch = cover(medium, 1.0, 0.0, 0.0)
m_dense = cover(full, 1.12, 0.5, 0.0)
# the densest stop: the canopy, with the crisp branch laid over it as the near layer
m_deep = np.minimum(m_dense, 0.25 + 0.75 * cover(medium, 1.0, 0.0, 0.0))

HEAD = (0.03, 0.30, 0.55)
comp(calm(m_branch, *HEAD), '#2c5a44', '#08170f', '#07150e', 0.78, '#fff0c0', 0.05, 'sparse')
comp(calm(m_dense, *HEAD), '#335f38', '#08170d', '#06130b', 0.80, '#ffe6a0', 0.07, 'medium')
comp(calm(m_deep, *HEAD), '#3f6630', '#08160b', '#051009', 0.84, '#ffd680', 0.10, 'full')

if os.path.exists(T + 'proof_sparse.png'):
    ims = [Image.open(T + 'proof_%s.png' % n).convert('RGB') for n in ['sparse', 'medium', 'full']]
    w, h = ims[0].size
    s = Image.new('RGB', (w * 3 + 80, h), (8, 8, 8))
    for i, im in enumerate(ims):
        s.paste(im, (i * (w + 40), 0))
    s.save(T + 'proof_sheet2.jpg', quality=90)
    print(s.size)
