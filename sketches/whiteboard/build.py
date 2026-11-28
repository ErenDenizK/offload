#!/usr/bin/env python3
"""Assemble the whiteboard page from board.json, texts.json and frames/*.jpg.

    python3 build.py        writes index.html (a body fragment, everything inline)

board.json holds the structure, codes and captions; texts.json (written by
capture.js) holds the prototype titles, questions, bets and plus/minus lists.
A frame whose file is missing is left out with a warning.
"""
import base64
import html
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
FW, FH = 260, 522          # frame size in world units (images are 548x1100)
GAP = 32                   # gap between frames
LIMIT = 8 * 1024 * 1024


def esc(s):
    return html.escape(s or "", quote=True)


def main():
    board = json.load(open(os.path.join(HERE, "board.json"), encoding="utf-8"))
    texts = json.load(open(os.path.join(HERE, "texts.json"), encoding="utf-8"))
    bands, order, missing = [], [], []
    for row in board["rows"]:
        t = texts[row["proto"]]
        groups = []
        for v in row["variants"]:
            vt = t["variants"][v["id"]]
            letter = v.get("label", v["key"])
            vname = f'{letter} · {vt["name"]}' if letter else vt["name"]
            frames = []
            for f in v["frames"]:
                path = os.path.join(HERE, "frames", f["code"] + ".jpg")
                if not os.path.exists(path):
                    missing.append(f["code"])
                    continue
                data = base64.b64encode(open(path, "rb").read()).decode()
                i = len(order)
                pk = f.get("pick", "")
                er = f.get("eren") or ["", ""]
                ecls = {"+": " e-yes", "-": " e-no", "~": " e-mid"}.get(er[0], "")
                elab = {"+": "Eren: evet", "-": "Eren: hayır", "~": "Eren: kısmen"}.get(er[0], "")
                order.append({"code": f["code"], "cap": f["caption"] + (" · Fable: " + pk if pk else "") + (" · " + elab + " · " + er[1] if elab else ""), "v": f'{row["key"]} · {vname}'})
                frames.append(
                    f'<figure class="fr{" pick" if pk else ""}{ecls}" data-i="{i}"><b class="code">{esc(f["code"])}</b>'
                    f'<img src="data:image/jpeg;base64,{data}" width="{FW}" height="{FH}" alt="{esc(f["code"])}" decoding="async" draggable="false">'
                    f'<figcaption>{esc(f["caption"])}</figcaption>{"<p class=pk>" + esc(pk) + "</p>" if pk else ""}{"<p class=en><b>" + elab + "</b> " + esc(er[1]) + "</p>" if elab else ""}</figure>'
                )
            if not frames:
                continue
            n = len(frames)
            width = n * FW + (n - 1) * GAP
            plus = "".join(f"<li><i>+</i>{esc(p)}</li>" for p in vt["plus"])
            minus = "".join(f"<li><i>−</i>{esc(m)}</li>" for m in vt["minus"])
            groups.append(
                f'<section class="var" style="width:{width}px">'
                f'<header class="vh"><h3>{esc(vname)}</h3><p>{esc(vt["bet"])}</p></header>'
                f'<div class="frames">{"".join(frames)}</div>'
                f'<div class="pm"><ul>{plus}</ul><ul>{minus}</ul></div></section>'
            )
        bands.append(
            f'<div class="band" data-row="{row["key"]}">'
            f'<header class="rh"><b>{row["key"]}</b><h2>{esc(t["title"])}</h2><p>{esc(t["question"])}</p></header>'
            f'{"".join(groups)}</div>'
        )

    chips = "".join(f'<button data-row="{r["key"]}" aria-label="{esc(texts[r["proto"]]["title"])}">{r["key"]}</button>' for r in board["rows"])
    page = TEMPLATE.replace("{{TITLE}}", esc(board["title"])) \
        .replace("{{BANDS}}", "\n".join(bands)) \
        .replace("{{CHIPS}}", chips) \
        .replace("{{ORDER}}", json.dumps(order, ensure_ascii=False).replace("</", "<\\/"))
    out = os.path.join(HERE, "index.html")
    open(out, "w", encoding="utf-8").write(page)
    size = os.path.getsize(out)
    print(f"index.html  {size / 1024 / 1024:.2f} MB  {len(order)} frames")
    if missing:
        print("missing frames (left out): " + ", ".join(missing))
    if size > LIMIT:
        sys.exit("index.html is larger than 8 MB")


TEMPLATE = r"""<title>{{TITLE}}</title>
<meta name="claude:viewport-fit-sides" content="cover">
<style>
:root{color-scheme:dark;--bg:#151515;--ink:#ecebe8;--mute:#8d8c88;--faint:#5f5e5b;--chip:#2a2a28;--line:#2c2c2a;--ui:rgba(36,36,34,.88);--pick:#7fe0b0;--eren:#ffb454}
html,body{height:100%;margin:0;overflow:hidden;background:var(--bg);color:var(--ink);font:14px/1.4 system-ui,-apple-system,"Segoe UI",sans-serif;-webkit-text-size-adjust:100%}
*{box-sizing:border-box}
button{font:inherit;color:inherit}
.vp{position:fixed;inset:0;overflow:hidden;touch-action:none;cursor:grab;background:var(--bg);user-select:none;-webkit-user-select:none;-webkit-touch-callout:none}
.vp.drag{cursor:grabbing}
.world{position:absolute;left:0;top:0;transform-origin:0 0;will-change:transform;display:flex;flex-direction:column;gap:176px;padding:0}
.band{display:flex;gap:160px;align-items:flex-start}
.rh{flex:none;width:440px;padding-top:8px}
.rh b{display:block;font-weight:700;font-size:232px;line-height:.86;letter-spacing:-.02em}
.rh h2{margin:32px 0 16px;font-size:56px;line-height:1.1;font-weight:650}
.rh p{margin:0;font-size:28px;line-height:1.4;color:var(--mute)}
.var{flex:none;display:flex;flex-direction:column;gap:40px}
.vh h3{margin:0 0 16px;font-size:48px;line-height:1.1;font-weight:650}
.vh p{margin:0;font-size:24px;line-height:1.45;color:var(--mute);max-width:1100px}
.frames{display:flex;gap:32px;align-items:flex-start}
.fr{margin:0;width:260px;flex:none;cursor:zoom-in}
.code{display:inline-block;margin:0 0 16px;padding:8px 16px;border-radius:16px;background:var(--chip);font-size:48px;line-height:1;font-weight:800;letter-spacing:.02em;color:#f6f5f2}
.fr img{display:block;width:260px;height:522px;border-radius:20px;outline:1px solid var(--line);background:#1d1d1c;pointer-events:none}
.fr.pick .code{background:var(--pick);color:#10231c}
.fr.pick img{outline:6px solid var(--pick);outline-offset:4px}
.pk{margin:10px 0 0;font-size:22px;line-height:1.3;font-weight:700;color:var(--pick)}
.en{margin:10px 0 0;font-size:22px;line-height:1.3;font-weight:600;color:var(--eren)}
.en b{display:block;font-weight:800}
.fr.e-yes img,.fr.e-mid img{box-shadow:0 0 0 14px var(--bg),0 0 0 20px var(--eren)}
.fr.e-mid img{box-shadow:0 0 0 14px var(--bg),0 0 0 17px var(--eren)}
.fr.e-no img{opacity:.3}
.fr.e-no .en{color:#b9b8b3}
.legend{position:fixed;right:16px;top:16px;z-index:5;display:flex;align-items:center;gap:8px;padding:8px 12px;border-radius:12px;background:var(--ui);font-size:13px;pointer-events:none}
.legend i{width:12px;height:12px;border-radius:4px;background:var(--pick)}
.fr figcaption{margin-top:16px;font-size:22px;line-height:1.3;color:var(--mute)}
.pm{display:grid;grid-template-columns:1fr 1fr;gap:40px}
.pm ul{margin:0;padding:0;list-style:none;display:flex;flex-direction:column;gap:8px}
.pm li{display:flex;gap:12px;font-size:17px;line-height:1.4;color:#b5b4b0}
.pm li i{font-style:normal;flex:none;width:16px;color:var(--ink);font-weight:700}
.pm ul+ul li{color:#9d9c98}
.hint{position:fixed;left:16px;top:16px;z-index:5;max-width:calc(100% - 32px);padding:8px 12px;border-radius:12px;background:var(--ui);color:var(--ink);font-size:13px;pointer-events:none;transition:opacity .8s ease}
.hint.off{opacity:0}
.ctl{position:fixed;left:50%;bottom:max(12px,env(safe-area-inset-bottom));transform:translateX(-50%);z-index:5;display:flex;gap:4px;align-items:center;padding:4px;border-radius:16px;background:var(--ui);backdrop-filter:blur(8px);-webkit-backdrop-filter:blur(8px)}
.ctl button{border:0;background:transparent;height:28px;min-width:28px;padding:0 10px;border-radius:12px;font-size:12px;cursor:pointer;color:var(--ink)}
.ctl button:hover{background:rgba(255,255,255,.08)}
.ctl button:active{background:rgba(255,255,255,.14)}
.ctl button.on{background:rgba(255,255,255,.14)}
.ctl .sep{width:1px;height:16px;background:rgba(255,255,255,.14);margin:0 4px}
.lb{position:fixed;inset:0;z-index:10;touch-action:none}
.lb[hidden]{display:none}
.lb-bg{position:absolute;inset:0;background:rgba(14,14,13,.72);backdrop-filter:blur(6px);-webkit-backdrop-filter:blur(6px);opacity:0;transition:opacity .28s ease}
.lb.on .lb-bg{opacity:1}
.lb-img{position:absolute;border-radius:16px;transform-origin:0 0;box-shadow:0 0 0 1px rgba(255,255,255,.06);user-select:none;-webkit-user-drag:none}
.lb-info{position:absolute;left:16px;right:16px;display:flex;gap:12px;align-items:baseline;justify-content:center;flex-wrap:wrap;opacity:0;transition:opacity .25s ease;pointer-events:none}
.lb.on .lb-info{opacity:1}
.lb-info b{font-size:20px;font-weight:800;letter-spacing:.02em;padding:4px 10px;border-radius:10px;background:var(--chip)}
.lb-info span{font-size:15px;color:var(--ink)}
.lb-info em{font-style:normal;font-size:13px;color:var(--mute)}
.lb button{position:absolute;border:0;background:var(--ui);color:var(--ink);cursor:pointer;opacity:0;transition:opacity .25s ease}
.lb.on button{opacity:1}
.lb-prev,.lb-next{top:50%;width:44px;height:44px;margin-top:-22px;border-radius:22px;font-size:22px;line-height:1}
.lb-prev{left:12px}.lb-next{right:12px}
.lb-x{top:12px;right:12px;height:32px;padding:0 14px;border-radius:16px;font-size:13px}
@media (max-width:600px){.lb-prev,.lb-next{top:auto;bottom:max(12px,env(safe-area-inset-bottom));margin:0}}
@media (prefers-reduced-motion:reduce){.lb-bg,.lb-info,.lb button,.hint{transition:none}}
</style>
<div class="vp" data-vp><div class="world" data-world>
{{BANDS}}
</div></div>
<div class="hint" data-hint>Kaydır, yakınlaştır. Bir kareye dokun, büyür. Kodunu söyle: GA1.</div>
<div class="legend"><i></i>Fable'ın beğendiği<i style="background:var(--eren);margin-left:10px"></i>Eren'in dediği<span style="opacity:.6;margin-left:10px">soluk: gitti</span></div>
<nav class="ctl" data-ctl><button data-act="fit">Sığdır</button><button data-act="out" aria-label="Uzaklaştır">−</button><button data-act="in" aria-label="Yakınlaştır">+</button><span class="sep"></span>{{CHIPS}}</nav>
<div class="lb" data-lb hidden><div class="lb-bg"></div><img class="lb-img" alt="" draggable="false"><div class="lb-info"><b></b><span></span><em></em></div><button class="lb-prev" aria-label="Önceki">‹</button><button class="lb-next" aria-label="Sonraki">›</button><button class="lb-x">Kapat</button></div>
<script>
(() => {
  const ORDER = {{ORDER}};
  const vp = document.querySelector('[data-vp]'), world = document.querySelector('[data-world]');
  const hint = document.querySelector('[data-hint]'), ctl = document.querySelector('[data-ctl]');
  const lb = document.querySelector('[data-lb]'), lbImg = lb.querySelector('.lb-img'), lbInfo = lb.querySelector('.lb-info');
  const frames = [...world.querySelectorAll('.fr')];
  const reduced = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let x = 0, y = 0, s = 1, fitS = 1, touched = false, anim = null, queued = false;

  const apply = () => { queued = false; world.style.transform = `translate3d(${x}px,${y}px,0) scale(${s})`; };
  const draw = () => { if (!queued) { queued = true; requestAnimationFrame(apply); } };
  const clampS = v => Math.min(3, Math.max(fitS * 0.6, v));
  const stop = () => { if (anim) { cancelAnimationFrame(anim); anim = null; } };

  function animateTo(tx, ty, ts, ms = 250){
    stop();
    if (reduced) { x = tx; y = ty; s = ts; draw(); return; }
    const x0 = x, y0 = y, s0 = s, t0 = performance.now();
    const ease = t => 1 - Math.pow(1 - t, 3);
    const step = now => {
      const k = ease(Math.min(1, (now - t0) / ms));
      // interpolate scale geometrically so the zoom feels even
      s = s0 * Math.pow(ts / s0, k); x = x0 + (tx - x0) * k; y = y0 + (ty - y0) * k; apply();
      anim = k < 1 ? requestAnimationFrame(step) : null;
    };
    anim = requestAnimationFrame(step);
  }
  const W = () => vp.clientWidth, H = () => vp.clientHeight;
  // the area content may use: margins, and room for the floating controls at the bottom
  function area(){ const m = Math.max(16, Math.min(W(), H()) * .03); const t = m + 32; return {l: m, t, w: W() - 2 * m, h: H() - t - (ctl.offsetHeight + 24)}; }
  function view(r, align){
    const a = area();
    let k = Math.min(a.w / r.w, a.h / r.h);
    if (align === 'row') {
      // a row is far wider than tall: keep frames readable, start at its left edge and let the finger pan
      const readable = 150 / 260;
      k = Math.min(a.h / r.h, Math.max(k, readable));
    }
    const tx = r.w * k <= a.w ? a.l + (a.w - r.w * k) / 2 - r.x * k : a.l - r.x * k;
    return [tx, a.t + (a.h - r.h * k) / 2 - r.y * k, k];
  }
  const worldRect = () => ({x: 0, y: 0, w: world.offsetWidth, h: world.offsetHeight});
  function fitAll(animate){
    const [tx, ty, k] = view(worldRect()); fitS = k;
    if (animate) animateTo(tx, ty, k); else { stop(); x = tx; y = ty; s = k; draw(); }
  }
  function fitRow(key){
    const b = world.querySelector(`.band[data-row="${key}"]`); if (!b) return;
    // on a narrow screen start at the first variant: the row header is one swipe to the left
    const v = b.querySelector('.var'), x0 = W() < 700 && v ? v.offsetLeft - 24 : b.offsetLeft;
    const [tx, ty, k] = view({x: x0, y: b.offsetTop, w: b.offsetLeft + b.offsetWidth - x0, h: b.offsetHeight}, 'row');
    animateTo(tx, ty, k);
  }
  function zoomAt(px, py, f){ const ns = clampS(s * f); x = px - (px - x) * ns / s; y = py - (py - y) * ns / s; s = ns; draw(); }
  const moved = () => { if (!touched) { touched = true; } stop(); setChip(null); };
  const setChip = key => ctl.querySelectorAll('[data-row]').forEach(b => b.classList.toggle('on', b.dataset.row === key));

  // ---- wheel: pan, ctrl/⌘ or pinch zooms around the cursor ----
  vp.addEventListener('wheel', e => {
    e.preventDefault(); moved();
    const unit = e.deltaMode === 1 ? 16 : e.deltaMode === 2 ? H() : 1;
    const dx = e.deltaX * unit, dy = e.deltaY * unit;
    if (e.ctrlKey || e.metaKey) zoomAt(e.clientX, e.clientY, Math.exp(-Math.max(-60, Math.min(60, dy)) * 0.01));
    else if (e.shiftKey && !dx) { x -= dy; draw(); }
    else { x -= dx; y -= dy; draw(); }
  }, {passive: false});

  // ---- Safari trackpad pinch (gesture events); ignored while touch pointers drive a pinch ----
  let gs = 1;
  vp.addEventListener('gesturestart', e => { e.preventDefault(); gs = 1; });
  vp.addEventListener('gesturechange', e => { e.preventDefault(); if (pts.size) return; moved(); zoomAt(e.clientX, e.clientY, e.scale / gs); gs = e.scale; });
  vp.addEventListener('gestureend', e => e.preventDefault());

  // ---- pointers: drag pans, two fingers pinch, a still tap opens a frame ----
  const pts = new Map();
  let tap = null, pinchPrev = null;
  const two = () => { const [a, b] = [...pts.values()]; return {d: Math.hypot(a.x - b.x, a.y - b.y), mx: (a.x + b.x) / 2, my: (a.y + b.y) / 2}; };
  vp.addEventListener('pointerdown', e => {
    if (e.pointerType === 'mouse' && e.button !== 0) return;
    vp.setPointerCapture(e.pointerId);
    pts.set(e.pointerId, {x: e.clientX, y: e.clientY});
    if (pts.size === 1) { const fr = e.target.closest('.fr'); tap = {x: e.clientX, y: e.clientY, i: fr ? +fr.dataset.i : -1}; vp.classList.add('drag'); }
    else { tap = null; pinchPrev = two(); }
    stop();
  });
  vp.addEventListener('pointermove', e => {
    const p = pts.get(e.pointerId); if (!p) return;
    const dx = e.clientX - p.x, dy = e.clientY - p.y;
    p.x = e.clientX; p.y = e.clientY;
    if (pts.size === 1) {
      if (tap && Math.hypot(e.clientX - tap.x, e.clientY - tap.y) < 6) return;
      if (tap) { tap = null; moved(); }
      x += dx; y += dy; draw();
    } else if (pts.size === 2) {
      const n = two(); moved();
      if (pinchPrev && pinchPrev.d > 0) { zoomAt(n.mx, n.my, n.d / pinchPrev.d); x += n.mx - pinchPrev.mx; y += n.my - pinchPrev.my; draw(); }
      pinchPrev = n;
    }
  });
  const up = e => {
    if (!pts.has(e.pointerId)) return;
    pts.delete(e.pointerId);
    if (pts.size === 1) pinchPrev = null;
    if (pts.size === 0) {
      vp.classList.remove('drag');
      if (e.type === 'pointerup' && tap && tap.i >= 0) open(tap.i);
      tap = null;
    }
  };
  vp.addEventListener('pointerup', up); vp.addEventListener('pointercancel', up);

  // ---- controls ----
  ctl.addEventListener('click', e => {
    const b = e.target.closest('button'); if (!b) return;
    const c = {x: W() / 2, y: area().t + area().h / 2};
    if (b.dataset.act === 'fit') { touched = false; setChip(null); fitAll(true); }
    else if (b.dataset.act === 'in' || b.dataset.act === 'out') {
      const ts = clampS(s * (b.dataset.act === 'in' ? 1.5 : 1 / 1.5));
      touched = true; animateTo(c.x - (c.x - x) * ts / s, c.y - (c.y - y) * ts / s, ts);
    }
    else if (b.dataset.row) { touched = true; fitRow(b.dataset.row); setChip(b.dataset.row); }
  });
  addEventListener('resize', () => { if (!touched) fitAll(false); else fitS = view(worldRect())[2]; });

  // ---- lightbox: grows out of the frame, prev/next, closes back into the frame ----
  let cur = -1, busy = false;
  function lbRect(){
    const vw = innerWidth, vh = innerHeight, narrow = vw <= 600;
    const side = narrow ? 12 : 72, top = narrow ? 56 : 24, bottom = narrow ? 120 : 72;
    const a = 548 / 1100, aw = vw - 2 * side, ah = vh - top - bottom;
    let h = ah, w = h * a; if (w > aw) { w = aw; h = w / a; }
    return {x: (vw - w) / 2, y: top + (ah - h) / 2, w, h};
  }
  function place(r){ Object.assign(lbImg.style, {left: r.x + 'px', top: r.y + 'px', width: r.w + 'px', height: r.h + 'px'}); lbInfo.style.top = (r.y + r.h + 14) + 'px'; }
  const fromFrame = (i, r) => { const f = frames[i].querySelector('img').getBoundingClientRect(); return `translate(${f.left - r.x}px,${f.top - r.y}px) scale(${f.width / r.w})`; };
  function fill(i){
    cur = i; const o = ORDER[i];
    lbImg.src = frames[i].querySelector('img').src;
    lbInfo.children[0].textContent = o.code; lbInfo.children[1].textContent = o.cap; lbInfo.children[2].textContent = o.v;
  }
  function open(i){
    if (busy) return; busy = true;
    fill(i); lb.hidden = false; const r = lbRect(); place(r);
    lbImg.style.transition = 'none'; lbImg.style.transform = fromFrame(i, r);
    lbImg.getBoundingClientRect();
    requestAnimationFrame(() => {
      lb.classList.add('on');
      lbImg.style.transition = reduced ? 'none' : 'transform .3s cubic-bezier(.2,.8,.2,1)'; lbImg.style.transform = 'none';
      setTimeout(() => { busy = false; }, 300);
    });
  }
  function close(){
    if (busy || lb.hidden) return; busy = true;
    const r = lbRect();
    lb.classList.remove('on');
    lbImg.style.transition = reduced ? 'none' : 'transform .28s cubic-bezier(.4,0,.2,1)'; lbImg.style.transform = fromFrame(cur, r);
    setTimeout(() => { lb.hidden = true; busy = false; }, reduced ? 0 : 290);
  }
  function go(d){
    if (busy || lb.hidden) return;
    const i = (cur + d + ORDER.length) % ORDER.length;
    lbImg.style.transition = 'none'; lbImg.style.transform = `translateX(${d * 24}px)`; lbImg.style.opacity = '.4';
    fill(i); lbImg.getBoundingClientRect();
    lbImg.style.transition = reduced ? 'none' : 'transform .22s ease, opacity .22s ease'; lbImg.style.transform = 'none'; lbImg.style.opacity = '1';
  }
  lb.querySelector('.lb-prev').addEventListener('click', e => { e.stopPropagation(); go(-1); });
  lb.querySelector('.lb-next').addEventListener('click', e => { e.stopPropagation(); go(1); });
  lb.querySelector('.lb-x').addEventListener('click', e => { e.stopPropagation(); close(); });
  let sw = null;
  lb.addEventListener('pointerdown', e => { if (e.target.closest('button')) return; sw = {x: e.clientX, y: e.clientY, t: e.target}; });
  lb.addEventListener('pointerup', e => {
    if (!sw) return; const dx = e.clientX - sw.x, dy = e.clientY - sw.y, t = sw.t; sw = null;
    if (Math.abs(dx) > 50 && Math.abs(dx) > Math.abs(dy)) go(dx < 0 ? 1 : -1);
    else if (Math.hypot(dx, dy) < 6 && t !== lbImg) close();
  });
  lb.addEventListener('wheel', e => e.preventDefault(), {passive: false});
  addEventListener('keydown', e => {
    if (lb.hidden) return;
    if (e.key === 'Escape') close(); else if (e.key === 'ArrowRight') go(1); else if (e.key === 'ArrowLeft') go(-1);
  });
  addEventListener('resize', () => { if (!lb.hidden) place(lbRect()); });

  fitAll(false);
  setTimeout(() => hint.classList.add('off'), 6000);
})();
</script>
"""

if __name__ == "__main__":
    main()
