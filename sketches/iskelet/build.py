#!/usr/bin/env python3
"""Inline İskelet into one body fragment: sketches/iskelet/dist/index.html.

Stdlib only. The publishing tool adds its own doctype/html/head/body, so the output
starts with <title> and the viewport meta, then style, markup and scripts.
Every theme-*.js and themes/*.js present is included, after core.js.
"""
import os
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
TITLE = 'Offload İskelet'


def script(path):
    src = path.read_text(encoding='utf-8')
    label = path.relative_to(HERE).as_posix()
    if '</script' in src.lower():
        sys.exit(f'build: {label} contains "</script", which would end the inline script early')
    return f'<script>/* {label} */\n{src}\n</script>'


def main():
    shell = (HERE / 'shell.html').read_text(encoding='utf-8')
    if '<!-- @scripts -->' not in shell:
        sys.exit('build: shell.html is missing <!-- @scripts -->')
    themes = sorted(HERE.glob('theme-*.js'))
    # the base theme first, so it is the default
    themes.sort(key=lambda p: (p.name != 'theme-base.js', p.name))
    # themes/old/ holds the unmaintained skins (Sakin, Sıcak, Minimal, the old Kil), kept for reference, out of the
    # build (pass 7); *_old.js files at the top level stay out as well
    themes += sorted(p for p in (HERE / 'themes').glob('*.js') if not p.stem.endswith('_old')) if (HERE / 'themes').is_dir() else []
    only = os.environ.get('OLI_ONLY')  # build with the base theme plus this one theme
    if only:
        themes = [p for p in themes if p.name == 'theme-base.js' or p.stem == only]
    scripts = [script(HERE / 'core.js')] + [script(p) for p in themes]
    # the build stamp at the right end of the tool strip (pass 10a): a short hash of what was built and the time,
    # so the owner can tell which build he is looking at
    import hashlib, datetime
    src = (HERE / 'core.js').read_bytes() + (HERE / 'core.css').read_bytes() + b''.join(p.read_bytes() for p in themes) + shell.encode()
    stamp = hashlib.sha1(src).hexdigest()[:7] + ' · ' + datetime.datetime.now().strftime('%d.%m %H:%M')
    shell = shell.replace('<!-- @stamp -->', stamp)
    body = shell.replace('<!-- @scripts -->', '\n'.join(scripts))
    bad = re.search(r'<(html|head|body|!doctype)[\s>]', body, flags=re.I)
    if bad:
        sys.exit(f'build: output must not contain <{bad.group(1)}>')
    if re.search(r'(src|href)=["\']https?:', body):
        sys.exit('build: no external requests allowed')
    out = '\n'.join([
        f'<title>{TITLE}</title>',
        '<meta name="claude:viewport-fit-sides" content="cover">',
        '<style>\n' + (HERE / 'core.css').read_text(encoding='utf-8') + '\n</style>',
        body,
    ]) + '\n'
    dist = pathlib.Path(os.environ['OLI_DIST']) if os.environ.get('OLI_DIST') else HERE / 'dist'
    dist.mkdir(parents=True, exist_ok=True)
    (dist / 'index.html').write_text(out, encoding='utf-8')
    names = ', '.join(p.relative_to(HERE).as_posix() for p in themes)
    print(f'build: dist/index.html, {len(out.encode()) // 1024} KB, themes: {names}')


if __name__ == '__main__':
    main()
