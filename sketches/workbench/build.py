#!/usr/bin/env python3
"""Inline the workbench into one file: sketches/workbench/dist/index.html.

Stdlib only. The Artifact tool adds its own <!doctype>/<html>/<head>/<body>,
so the output starts with <title> and the viewport meta, then style, markup
and scripts.
"""
import base64
import os
import pathlib
import re
import sys

HERE = pathlib.Path(__file__).resolve().parent
TITLE = 'Offload Sketch 01'


def read(name):
    return (HERE / name).read_text(encoding='utf-8')


def script(src, label):
    if '</script' in src.lower():
        sys.exit(f'build: {label} contains "</script", which would end the inline script early')
    return f'<script>/* {label} */\n{src}\n</script>'


def protos():
    files = sorted((HERE / 'protos').glob('*.js'))
    # newest questions first in the list: the ported flow goes last
    files.sort(key=lambda p: (p.stem == 'flow', p.stem))
    return files


def inline_thumbs(html):
    missing = []

    def repl(m):
        q, name = m.group(1), m.group(2)
        f = HERE / 'log' / name
        if not f.exists():
            missing.append(name)
            return m.group(0)
        data = base64.b64encode(f.read_bytes()).decode('ascii')
        return f'{q}data:image/jpeg;base64,{data}{q}'

    out = re.sub(r"(['\"])log/([\w.-]+\.jpg)\1", repl, html)
    for name in missing:
        print(f'build: warning, log/{name} not found (run: node shoot.js --thumbs)', file=sys.stderr)
    return out


def main():
    shell = read('shell.html')
    logic = re.sub(r'<!--.*?-->', '', read('logic.tr.html'), flags=re.S).strip()
    scripts = [script(read('kit.js'), 'kit.js'), script(read('data.js'), 'data.js')]
    scripts += [script(p.read_text(encoding='utf-8'), 'protos/' + p.name) for p in protos()]

    for marker in ('<!-- @logic -->', '<!-- @scripts -->'):
        if marker not in shell:
            sys.exit(f'build: shell.html is missing {marker}')
    body = shell.replace('<!-- @logic -->', logic).replace('<!-- @scripts -->', '\n'.join(scripts))
    body = inline_thumbs(body)

    bad = re.search(r'<(html|head|body|!doctype)[\s>]', body, flags=re.I)
    if bad:
        sys.exit(f'build: output must not contain <{bad.group(1)}> (the Artifact tool adds it)')

    out = '\n'.join([
        f'<title>{TITLE}</title>',
        '<meta name="claude:viewport-fit-sides" content="cover">',
        '<style>\n' + read('kit.css') + '\n</style>',
        body,
    ]) + '\n'
    dist = pathlib.Path(os.environ['OL_DIST']) if os.environ.get('OL_DIST') else HERE / 'dist'
    dist.mkdir(parents=True, exist_ok=True)
    (dist / 'index.html').write_text(out, encoding='utf-8')
    names = ', '.join(p.stem for p in protos())
    print(f'build: dist/index.html, {len(out.encode()) // 1024} KB, protos: {names}')


if __name__ == '__main__':
    main()
