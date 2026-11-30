#!/usr/bin/env python3
"""Build sketches/settings/index.html: one self-contained file.

Copies (read-only) from sketches/worlds/round5.html: the skeleton's core CSS and the Kil theme CSS, the real home
template, the colour helpers, the worlds of round 5, the light shaders and the shared light renderer. Adds this
sketch's own CSS, markup, notes and script from src/. Stdlib only.
"""
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
R5 = (HERE.parent / 'worlds' / 'round5.html').read_text(encoding='utf-8')
lines = R5.split('\n')


def between(start, end, inclusive_start=True):
    i = R5.index(start)
    j = R5.index(end, i + len(start))
    return R5[i if inclusive_start else i + len(start):j]


# CSS: the three style blocks up to (not including) the gallery page's own tool CSS
styles = re.findall(r'<style>(.*?)</style>', R5, flags=re.S)
css3 = styles[2].split('/* ---------- the gallery page: a tool')[0]
# the gallery froze every control of the home; here the home stays still too, but our own controls live
css3 = css3.replace('.oli .o-home button,.oli .o-home [role=button],.oli .o-bot{pointer-events:none;cursor:inherit}',
                    '.oli .o-home button,.oli .o-home [role=button]{pointer-events:none;cursor:inherit}')
copied_css = styles[0] + styles[1] + css3

tpl = between('<template id="tpl">', '</template>', inclusive_start=False).replace('__K__', '-1')

script = re.findall(r'<script>(.*?)</script>', R5, flags=re.S)[0]
helpers = script.split('/* ---------- the gallery: one tile per world')[0]          # OKC, worlds, shaders, makeTile
prep = script[script.index('const hex3 = h => OKC.hexRgb(h);'):script.index('/* one phone: the real home')]
light = script[script.index('/* ---------- the shared light renderer ---------- */'):script.index('/* ---------- the grid ---------- */')]
copied_js = (helpers + '\nconst FW = 390;\nconst reduce = matchMedia("(prefers-reduced-motion: reduce)").matches;\n'
             + 'const NEW_LIGHT = {}, FLOOR = {};\n' + prep + light)

src = lambda n: (HERE / 'src' / n).read_text(encoding='utf-8')
body = src('body.html').replace('<!-- @home -->', tpl).replace('<!-- @notes -->', src('notes.html'))
for part in (copied_js, src('app.js')):
    if '</script' in part.lower():
        sys.exit('build: a script contains "</script"')

out = f'''<!doctype html>
<html lang="tr">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>Ayarlar</title>
<style>
/* ===== copied from sketches/worlds/round5.html (skeleton core CSS, Kil theme, per-world fixes) ===== */
{copied_css}
</style>
<style>
/* ===== this sketch ===== */
{src('app.css')}
</style>
</head>
<body>
{body}
<script>
'use strict';
/* ===== copied from sketches/worlds/round5.html (colour helpers, worlds, light) ===== */
{copied_js}
</script>
<script>
/* ===== this sketch ===== */
{src('app.js')}
</script>
</body>
</html>
'''
if re.search(r'(src|href)=["\']https?:', out):
    sys.exit('build: no external requests allowed')
(HERE / 'index.html').write_text(out, encoding='utf-8')
print('built', len(out) // 1024, 'KB')
