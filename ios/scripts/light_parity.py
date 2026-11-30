#!/usr/bin/env python3
"""The app's light against its GLSL at a pinned uT (docs/native_parity.md §7: frame p95 ΔE ≤ 8).

    python3 ios/scripts/light_parity.py [--world water] [--fullness 0] [--time 3] [--out DIR] [--no-capture]

1. Compiles Generated/Tokens.swift + Worlds.swift with a small main that prints the world's uniforms at that time
   (the same numbers LightView feeds both passes).
2. Captures the app's Gallery state `light.only` (the light alone in the 390 × 780 canvas) on the simulator with
   -world, -worldFullness and -lightTime, and box-averages it from 3 px/pt to the composite's 1.5 px/pt.
3. Writes DIR/light_parity.html: the generated GLSL (the world's light pass, then composite_pass.frag.glsl) run in
   WebGL at the same sizes (light 195 × 390, composite 585 × 1170) and uniforms, the raw surface tile, and the app's
   frame. The page compares the two in CIELAB (ΔE76) and writes p50 / p95 / max into its <pre id="result">.
Open the page in a browser with WebGL (the built-in browser pane) and read the result; nothing leaves the page.

Two substitutions in the reference, both so that the same frame is computed, not a different design:
- the tile is sampled top-down (Metal's fragment origin is top-left, WebGL's bottom-left);
- the sand's speck colours are the world's (material.speckWarm / speckCool), as the app's composite has them.
"""
import argparse, base64, json, os, subprocess, sys, tempfile, time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GEN = os.path.join(ROOT, "ios/Offload/Offload/Generated")
ASSETS = os.path.join(ROOT, "design/reference/assets")
UDID = "8D39622F-F582-4B30-9416-1C68395EC3E5"
BID = "com.example.offload"
APP = os.path.join(ROOT, "ios/.build-sim/sim/Build/Products/Debug-iphonesimulator/Offload.app")

DUMP = r'''
import Foundation
let a = CommandLine.arguments
let w = World.world(WorldID(rawValue: a[1])!, fullness: Double(a[2])!), t = Double(a[3])!
func c(_ x: RGBA) -> [Double] { [x.r, x.g, x.b] }
let o: [String: Any] = [
  "function": w.light.function.rawValue, "lightT": Double(w.light.lightT(t)), "compT": Double(Tokens.Background.compositeT(t)),
  "sw": w.light.swell, "sc": w.light.scale, "warm": w.light.warm, "mat": Double(w.light.floor.material),
  "top": c(w.room.top), "mid": c(w.room.mid), "deep": c(w.room.deep), "light": c(w.room.light), "glow": c(w.room.glow),
  "spkA": c(w.material.speckWarm), "spkB": c(w.material.speckCool)]
print(String(data: try! JSONSerialization.data(withJSONObject: o, options: [.sortedKeys]), encoding: .utf8)!)
'''


def uniforms(world, fullness, t):
    with tempfile.TemporaryDirectory() as d:
        main = os.path.join(d, "main.swift"); open(main, "w").write(DUMP)
        exe = os.path.join(d, "dump")
        subprocess.run(["xcrun", "swiftc", "-swift-version", "6", os.path.join(GEN, "Tokens.swift"),
                        os.path.join(GEN, "Worlds.swift"), main, "-o", exe], check=True, capture_output=True)
        return json.loads(subprocess.run([exe, world, str(fullness), str(t)], check=True, capture_output=True, text=True).stdout)


def capture(world, fullness, t, path):
    sim = lambda *a: subprocess.run(["xcrun", "simctl", *a], capture_output=True)
    sim("install", UDID, APP)
    sim("terminate", UDID, BID)
    sim("launch", UDID, BID, "-gallery", "light.only", "-world", world, "-worldFullness", str(fullness),
        "-lightTime", str(t), "-botStill")
    time.sleep(5)
    sim("io", UDID, "screenshot", "--type=png", "--mask=ignored", path)
    sim("terminate", UDID, BID)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--world", default="water"); ap.add_argument("--fullness", type=float, default=0)
    ap.add_argument("--time", type=float, default=3); ap.add_argument("--out", default=os.path.join(ROOT, "ios/.shots/light_parity"))
    ap.add_argument("--no-capture", action="store_true")
    a = ap.parse_args()
    os.makedirs(a.out, exist_ok=True)
    from PIL import Image
    import numpy as np

    u = uniforms(a.world, a.fullness, a.time)
    shot = os.path.join(a.out, f"app_{a.world}_{a.fullness}_{a.time}.png")
    if not a.no_capture:
        capture(a.world, a.fullness, a.time, shot)
    im = np.asarray(Image.open(shot).convert("RGB"), dtype=np.float64)
    x0 = (im.shape[1] - 1170) // 2
    im = im[0:2340, x0:x0 + 1170]
    app = im.reshape(1170, 2, 585, 2, 3).mean(axis=(1, 3)).round().astype(np.uint8)   # 3 px/pt → 1.5 px/pt
    tile = np.asarray(Image.open(os.path.join(ASSETS, "surface_tile_512.png")).convert("RGBA"), dtype=np.uint8)

    light = open(os.path.join(ASSETS, "light_curved.glsl" if u["function"] == "curved" else "light_pass.frag.glsl")).read()
    comp = open(os.path.join(ASSETS, "composite_pass.frag.glsl")).read()
    tile_old = "texture2D(uTile, gl_FragCoord.xy / 512.)"
    spk_old = "mix(vec3(1., .82, .64), vec3(.8, .72, 1.), step(.5, T.a))"
    assert tile_old in comp and spk_old in comp, "composite_pass.frag.glsl changed: update the substitutions"
    comp = comp.replace(tile_old, "texture2D(uTile, vec2(gl_FragCoord.x, uRes.y - gl_FragCoord.y) / 512.)")
    comp = comp.replace(spk_old, "mix(cSpkA, cSpkB, step(.5, T.a))").replace("uniform vec3 cTop,", "uniform vec3 cSpkA, cSpkB, cTop,")

    page = PAGE.replace("@@U@@", json.dumps(u)).replace("@@LIGHT@@", json.dumps(light)).replace("@@COMP@@", json.dumps(comp))
    page = page.replace("@@TILE@@", base64.b64encode(tile.tobytes()).decode()).replace("@@APP@@", base64.b64encode(app.tobytes()).decode())
    page = page.replace("@@LABEL@@", f"{a.world} fullness {a.fullness}, time {a.time} (uT {u['lightT']:.3f})")
    out = os.path.join(a.out, "light_parity.html")
    open(out, "w").write(page)
    print(json.dumps(u)); print("open in a WebGL browser:", "file://" + out)


PAGE = r'''<!doctype html><meta charset="utf-8"><title>light parity</title>
<body style="background:#111;color:#eee;font:13px monospace"><pre id="result">running…</pre><canvas id="c" width="585" height="1170" style="width:195px"></canvas>
<script>
const U = @@U@@, LIGHT = @@LIGHT@@, COMP = @@COMP@@, LABEL = "@@LABEL@@";
const b64 = s => Uint8Array.from(atob(s), ch => ch.charCodeAt(0));
const TILE = b64("@@TILE@@"), APP = b64("@@APP@@");
const out = document.getElementById('result');
try {
  const cv = document.getElementById('c'), gl = cv.getContext('webgl', {preserveDrawingBuffer: true, antialias: false, premultipliedAlpha: false});
  if (!gl.getShaderPrecisionFormat(gl.FRAGMENT_SHADER, gl.HIGH_FLOAT).precision) throw 'no highp in fragment shaders';
  const VS = 'attribute vec2 a; void main() { gl_Position = vec4(a, 0., 1.); }';
  function prog(fs) {
    const p = gl.createProgram();
    for (const [t, s] of [[gl.VERTEX_SHADER, VS], [gl.FRAGMENT_SHADER, fs]]) {
      const sh = gl.createShader(t); gl.shaderSource(sh, s); gl.compileShader(sh);
      if (!gl.getShaderParameter(sh, gl.COMPILE_STATUS)) throw gl.getShaderInfoLog(sh);
      gl.attachShader(p, sh);
    }
    gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw gl.getProgramInfoLog(p); return p;
  }
  const buf = gl.createBuffer(); gl.bindBuffer(gl.ARRAY_BUFFER, buf);
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  function draw(p) { const l = gl.getAttribLocation(p, 'a'); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 2, gl.FLOAT, false, 0, 0); gl.drawArrays(gl.TRIANGLES, 0, 3); }
  const set = (p, n, ...v) => { const l = gl.getUniformLocation(p, n); if (l) gl['uniform' + v.length + 'f'](l, ...v); };
  gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL, false); gl.pixelStorei(gl.UNPACK_COLORSPACE_CONVERSION_WEBGL, gl.NONE);
  // pass 1: the light at points × 0.5 (195 × 390), RGBA8, sampled linearly by the composite
  const LW = 195, LH = 390, CW = 585, CH = 1170, span = [390, 780];
  const lt = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, lt);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, LW, LH, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
  for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
  const fb = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, lt, 0);
  const lp = prog(LIGHT); gl.useProgram(lp); gl.viewport(0, 0, LW, LH);
  set(lp, 'uRes', LW, LH); set(lp, 'uOrig', 0, 0); set(lp, 'uSpan', ...span);
  set(lp, 'uT', U.lightT); set(lp, 'uSw', U.sw); set(lp, 'uSc', U.sc); set(lp, 'uThink', 0); set(lp, 'uListen', 0);
  set(lp, 'uSet', 0, 0, -1); set(lp, 'uSetGain', 0);
  draw(lp);
  // the raw tile, unpremultiplied bytes, nearest + repeat
  const tt = gl.createTexture(); gl.activeTexture(gl.TEXTURE1); gl.bindTexture(gl.TEXTURE_2D, tt);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 512, 512, 0, gl.RGBA, gl.UNSIGNED_BYTE, TILE);
  for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, gl.NEAREST], [gl.TEXTURE_MAG_FILTER, gl.NEAREST], [gl.TEXTURE_WRAP_S, gl.REPEAT], [gl.TEXTURE_WRAP_T, gl.REPEAT]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
  // pass 2: the composite at 1.5 px/pt (585 × 1170)
  gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.viewport(0, 0, CW, CH);
  const cp = prog(COMP); gl.useProgram(cp);
  gl.activeTexture(gl.TEXTURE0); gl.bindTexture(gl.TEXTURE_2D, lt);
  gl.uniform1i(gl.getUniformLocation(cp, 'uL'), 0); gl.uniform1i(gl.getUniformLocation(cp, 'uTile'), 1);
  set(cp, 'uRes', CW, CH); set(cp, 'uOrig', 0, 0); set(cp, 'uSpan', ...span);
  set(cp, 'uT', U.compT); set(cp, 'uMat', U.mat); set(cp, 'uWarm', U.warm);
  for (const [n, k] of [['cTop', 'top'], ['cMid', 'mid'], ['cDeep', 'deep'], ['cLight0', 'light'], ['cGlow', 'glow'], ['cSpkA', 'spkA'], ['cSpkB', 'spkB']]) set(cp, n, ...U[k]);
  draw(cp);
  const px = new Uint8Array(CW * CH * 4); gl.readPixels(0, 0, CW, CH, gl.RGBA, gl.UNSIGNED_BYTE, px);
  // CIELAB (D65) from sRGB bytes
  const lin = v => { v /= 255; return v <= 0.04045 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); };
  const f = t => t > 216 / 24389 ? Math.cbrt(t) : (24389 / 27 * t + 16) / 116;
  function lab(r, g, b) {
    r = lin(r); g = lin(g); b = lin(b);
    const X = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047, Y = 0.2126 * r + 0.7152 * g + 0.0722 * b, Z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883;
    const fx = f(X), fy = f(Y), fz = f(Z); return [116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)];
  }
  const d = new Float32Array(CW * CH); let mean = 0;
  for (let y = 0; y < CH; y++) for (let x = 0; x < CW; x++) {
    const g = ((CH - 1 - y) * CW + x) * 4, a = (y * CW + x) * 3;     // readPixels rows are bottom-up
    const p = lab(px[g], px[g + 1], px[g + 2]), q = lab(APP[a], APP[a + 1], APP[a + 2]);
    const e = Math.hypot(p[0] - q[0], p[1] - q[1], p[2] - q[2]); d[y * CW + x] = e; mean += e;
  }
  const s = Float32Array.from(d).sort(), at = k => s[Math.min(s.length - 1, Math.floor(k * s.length))];
  out.textContent = `${LABEL}\nΔE76 mean ${(mean / d.length).toFixed(2)} · p50 ${at(.5).toFixed(2)} · p95 ${at(.95).toFixed(2)} · max ${s[s.length - 1].toFixed(2)}\n` +
    `tolerance p95 ≤ 8: ${at(.95) <= 8 ? 'PASS' : 'FAIL'}`;
} catch (e) { out.textContent = 'ERROR ' + e; }
</script>
'''

if __name__ == "__main__":
    sys.exit(main())
