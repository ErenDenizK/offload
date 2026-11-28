#!/usr/bin/env python3
"""Inline shell.html + direction modules into dist/index.html (body fragment)."""
import os
import pathlib

HERE = pathlib.Path(__file__).resolve().parent
IDS = ["kece", "su", "murekkep", "kil"]

shell = (HERE / "shell.html").read_text(encoding="utf-8")
if os.environ.get("OLD_STUB"):
    files = [HERE / ".shots" / "stub.js"]
else:
    files = [HERE / f"{i}.js" for i in IDS if (HERE / f"{i}.js").exists()]

parts = []
for f in files:
    src = f.read_text(encoding="utf-8").replace("</script", "<\\/script")
    parts.append(f"<script>\n/* {f.name} */\n{src}\n</script>")

out = shell.replace("<!--MODULES-->", "\n".join(parts))
assert out.startswith('<title>Offload Yönler</title>\n<meta name="claude:viewport-fit-sides" content="cover">')
import re
chk = out.replace("http://www.w3.org/", "")
for bad in (r"<html[\s>]", r"<head[\s>]", r"<body[\s>]", r"https?://"):
    assert not re.search(bad, chk), bad
dist = HERE / "dist"
dist.mkdir(exist_ok=True)
(dist / "index.html").write_text(out, encoding="utf-8")
print(f"built dist/index.html ({len(out)} bytes) from: {', '.join(f.name for f in files) or 'no modules'}")
