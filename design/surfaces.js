/* Every visual layer the native views need, read from the running prototype (called by design/extract.js).
   Each surface is a real element of the build: a live one where the home shows it, otherwise a probe, a small piece
   of the build's own markup placed inside the layer it lives in (flow, pop, stage), so the build's own CSS (core.css
   and the Kil skin, with their ancestor selectors) applies to it exactly as in the app. Per surface: ground, every
   background layer (linear / radial gradient with stops, size, position, repeat), every box-shadow layer, corners,
   filters (drop shadows, brightness), mask, text colour and shadow, opacity, size and padding; and, by reading it again
   with another area colour, which colours depend on the area. Colours are resolved by the browser to sRGB 8-bit. */
const AREA_A = 'lilac', AREA_B = 'sky';
const T = (cls, inner = '', attrs = '') => `<div class="${cls}" ${attrs}>${inner}</div>`;
const ROW = (extra = '', probe = 'row') => `<div class="o-thing o-small ${extra}" data-probe="${probe}" data-c><button class="o-mark" data-probe="${probe}.mark"><i class="o-mark-dot is-drawn" data-probe="${probe}.markDot"></i></button><div class="o-thing-body" data-probe="${probe}.body"><div class="o-thing-main"><span class="o-thing-title" data-probe="${probe}.title">Masayı topla</span><span class="o-thing-meta" data-probe="${probe}.meta"><span class="o-area" data-probe="${probe}.area">Ev</span> · bugün</span></div></div></div>`;
const LEAF = (small, p) => `<span class="o-due${small ? ' is-small' : ''}" data-c><span class="o-due-hr" data-probe="${p}.hour">23:59</span><span class="o-leaf" data-probe="${p}"><b data-probe="${p}.band">CMT</b><span data-probe="${p}.day">28</span></span></span>`;
const MK = cls => `<svg class="kil-mk ${cls}" width="25" height="25" viewBox="0 0 24 24"></svg>`;

const FLOW_PROBES = `
<section class="o-section o-today" data-probe-root>
  <p class="o-label" data-probe="section.label">Bugün</p>
  ${ROW()} ${ROW('is-quiet', 'row.quiet')} ${ROW('is-passed', 'row.passed')} ${ROW('is-placed', 'row.placed')}
  <div class="o-done" data-probe="done" data-c><span class="o-mark"><i class="o-mark-dot is-drawn" data-probe="done.markDot"></i></span><span class="o-done-title" data-probe="done.title">Duş</span><span class="o-done-note" data-probe="done.note">bitti</span></div>
  <div class="o-dropped" data-probe="dropped" data-c><span class="o-mark"><i class="o-mark-dot is-drawn"></i></span><span class="o-done-title" data-probe="dropped.title">Staj maili</span><span class="o-done-note" data-probe="dropped.note">bıraktın</span></div>
  <div class="o-thing o-small" data-c><div class="o-thing-body"><div class="o-thing-main"><span class="o-thing-title">Burs</span></div>${LEAF(false, 'leaf')}</div></div>
  <div class="o-thing o-small" data-c><div class="o-thing-body"><div class="o-thing-main"><span class="o-thing-title">Burs</span></div>${LEAF(true, 'leaf.small')}</div></div>
  <div class="o-stack o-stack-group" data-probe="group" data-c><button class="o-stack-title" data-title data-probe="group.title"><span class="o-stack-sign" data-n="3" data-probe="group.sign"><i class="o-pile-0" data-probe="group.pile0"><svg class="kil-mk kil-mk-r" data-probe="group.pileMark" width="25" height="25" viewBox="0 0 24 24"></svg></i><i class="o-pile-1" data-probe="group.pile1">${MK('kil-mk-r')}</i><i class="o-pile-2" data-probe="group.pile2">${MK('kil-mk-r')}</i></span><span class="o-stack-head"><span class="o-stack-name" data-probe="group.name">Ev</span></span><span class="o-stack-count" data-probe="group.count">4</span></button><div class="o-stack-body" data-body><div class="o-stack-inner"></div></div></div>
  <div class="o-stack o-stack-group is-open" data-probe="group.open" data-c><button class="o-stack-title" data-title></button><div class="o-stack-body" data-body data-probe="group.body"><div class="o-stack-inner" data-probe="group.inner">
    <div class="o-thing o-small o-pc is-full" data-probe="piece" data-c><div class="o-thing-body"><span class="o-thing-title">Duş</span></div></div>
    <div class="o-thing o-small o-pc is-sq" data-probe="piece.square" data-c><button class="o-mark"><i class="o-mark-dot is-drawn"></i></button><div class="o-thing-body"><div class="o-thing-main"><span class="o-thing-title" data-probe="piece.square.title">Duş</span></div></div></div></div></div></div>
  <div class="o-pinned o-work" data-probe="work" data-c><div class="o-work-back" data-probe="work.back"><div class="o-work-head"><span class="o-work-title" data-probe="work.title">Dönem projesi</span></div><div class="o-work-days" data-probe="work.days"><i class="o-wd is-done" data-probe="work.day.done" style="--h:6;--hh:1"></i><i class="o-wd is-today" data-probe="work.day.today" style="--h:3;--hh:.5"></i><i class="o-wd is-later" data-probe="work.day.later" style="--h:4;--hh:.6"></i></div><div class="o-work-labels" data-probe="work.labels"><u>önce</u></div></div>${ROW('o-share', 'share')}</div>
  <div class="o-pinned o-work is-open" data-probe="work.open" data-c><div class="o-work-back" data-probe="work.open.back"><div class="o-work-head"><span class="o-work-title" data-probe="work.open.title">Dönem projesi</span></div><div class="o-work-days" data-probe="work.open.days"><i class="o-wd is-done" data-probe="work.open.day.done" style="--h:6;--hh:1"></i><i class="o-wd is-today" data-probe="work.open.day.today" style="--h:3;--hh:.5"></i><i class="o-wd is-later" data-probe="work.open.day.later" style="--h:4;--hh:.6"></i></div><div class="o-work-labels" data-probe="work.open.labels"><u data-probe="work.open.label">önce <b data-probe="work.open.labelNum">6</b></u><u class="is-today" data-probe="work.open.labelToday">bugün <b data-probe="work.open.labelTodayNum">3</b></u></div></div>${ROW('o-share', 'share.attached')}</div>
  <div class="o-pinned o-work is-open"><div class="o-work-back"></div><div class="o-done is-share" data-probe="share.doneAttached" data-c><span class="o-mark"><i class="o-mark-dot is-drawn"></i></span><span class="o-done-title">Literatür özeti</span></div></div>
  <div class="o-pinned o-work"><div class="o-work-back"></div><div class="o-dropped" data-probe="share.droppedPinned" data-c><span class="o-mark"><i class="o-mark-dot is-drawn"></i></span><span class="o-done-title">Literatür özeti</span></div></div>
</section>
<section class="o-dl" data-probe="strip"><p class="o-label o-dl-label" data-probe="strip.label">Teslimler <span data-probe="strip.labelCount">3</span></p><div class="o-dl-box" data-probe="strip.box"><div class="o-dl-view" data-probe="strip.view"><div class="o-dl-track">
  <button class="o-dl-card" data-probe="strip.card" data-c><div class="o-dl-top">${LEAF(false, 'strip.leaf')}</div><p class="o-dl-name" data-probe="strip.name">Fizik lab raporu</p></button>
  <button class="o-dl-card o-dl-more" data-probe="strip.more"><p class="o-dl-name">Hepsi</p><span class="o-dl-area" data-probe="strip.moreArea">5 teslim</span></button></div></div>
  <div class="o-dl-bar" data-probe="strip.bar"><div class="o-dl-days" style="--n:9"><button class="o-dl-day has in" data-probe="strip.dayIn" data-c><i data-probe="strip.dot"></i>Bgn</button><button class="o-dl-day" data-probe="strip.day">Paz</button></div><span class="o-dl-win" data-probe="strip.window"></span></div></div>
  <p class="o-dl-none" data-probe="strip.none">Bu hafta teslim yok.</p></section>
<button class="o-past-line" data-probe="past.line">Dün dört şey kapandı</button>
<div class="o-day" data-probe="day" style="height:44px"><div class="o-day-tx" data-probe="day.time"><em data-probe="day.em">17:00</em></div><div class="o-day-tx" data-probe="day.end"><em class="is-end" data-probe="day.emEnd">22:00</em></div><div class="o-day-tx o-day-nm" data-probe="day.name">Grup toplantısı</div><div class="o-day-tx o-day-dt" data-probe="day.length">1 saat</div><div class="o-day-tx o-day-fr" data-probe="day.free">2 sa boş</div><div class="o-day-tx o-day-sep" data-probe="day.sep">·</div></div>
<section class="o-section o-coming"><div class="o-stack o-stack-day is-open" data-probe="dayStack"><button class="o-stack-title" data-title><span class="o-stack-head"><span class="o-stack-name">Pazartesi</span></span></button><div class="o-stack-body" data-body><div class="o-stack-inner"><div class="o-stack-shape" data-probe="dayStack.shape"><span><b data-probe="dayStack.shapeTime">09:00</b> Calculus I</span> <i data-probe="dayStack.shapeSep">·</i></div></div></div></div></section>`;

const POP_PROBES = `
<div class="o-pop-scroll o-pop-a" data-probe-root><div class="o-pop-card has-body" data-probe="pop.card" data-c><div class="o-pop-head" data-probe="pop.headBox">${ROW('', 'pop.head')}</div>
  <div class="o-pop-bd" data-probe="pop.band"><div class="o-pop-bandl" data-probe="pop.bandLine"><span>önce 6</span><span class="is-today" data-probe="pop.bandToday">bugün 3</span></div></div>
  <div class="o-pop-talk" data-probe="pop.talk"><span class="o-pop-botslot" data-probe="pop.botslot"></span><div class="o-pop-talk-body"><p class="o-say" data-probe="pop.say"><span class="o-say-f">Burs başvurusunun imzalı formu.</span><span class="o-say-ask" data-probe="pop.ask">Yeni bir tarih koyalım mı?</span></p>
  <div class="o-menu" data-probe="menu"><button class="o-menu-head" data-probe="menu.head">Bugün değil</button><button class="o-menu-part" data-probe="menu.part">Yarına</button><button class="o-menu-part is-chosen" data-probe="menu.chosen">Bir gün seç</button><button class="o-menu-part" disabled data-probe="menu.disabled">Sonra</button></div>
  <button class="o-menu-or" data-probe="menu.or">ya da söyle</button></div></div></div><div class="o-pop-bd"><div class="o-steps" data-probe="steps"><p class="o-steps-label" data-probe="steps.label">Adımlar <span class="o-steps-count" data-probe="steps.count">2/3</span></p><div class="o-step is-done" data-probe="step.done" data-c><span class="o-mark"><i class="o-mark-dot is-drawn" data-probe="step.doneDot"></i></span><span class="o-step-title" data-probe="step.doneTitle">Verileri gir</span></div><div class="o-step" data-probe="step" data-c><span class="o-mark"><i class="o-mark-dot is-drawn"></i></span><span class="o-step-title" data-probe="step.title">Sonuç bölümünü yaz</span></div></div></div></div>
<div class="o-pop-scroll o-pop-rev"><div class="o-pop-card o-due-card" data-probe="overview.card"><div class="o-due-days"><div class="o-due-day"><div class="o-due-dayhead" data-probe="overview.dayhead"><span class="o-due-dayname" data-probe="overview.dayname">Bugün</span><span class="o-due-left" data-probe="overview.left">bu gece</span></div>
  <button class="o-due-row" data-probe="overview.row" data-c><span class="o-mark"><i class="o-mark-dot is-drawn"></i></span><span class="o-due-rowt" data-probe="overview.rowTitle">Fizik lab raporu</span><span class="o-due-rowh" data-probe="overview.rowHour">23:59</span></button></div></div></div></div>
<div class="o-pop-scroll o-pop-rev"><div class="o-pop-card o-past-card" data-probe="past.card"><div class="o-past-week"><h2 class="o-pop-title" data-probe="past.title">Bu hafta</h2><span class="o-past-range" data-probe="past.range">23–27 Kasım</span></div><div class="o-past-days"><div class="o-stack o-stack-past" data-probe="past.stack"><button class="o-stack-title" data-title><span class="o-stack-head"><span class="o-stack-name">Dün</span></span></button><div class="o-stack-body" data-body><div class="o-stack-inner"></div></div></div></div><button class="o-past-more" data-probe="past.more">Önceki hafta</button></div></div>`;

const STAGE_PROBES = `
<div data-probe-root style="position:absolute;inset:0">
<div class="o-lyric"><div class="o-lyric-flow"><p class="o-lyric-line" data-probe="lyric.earlier">Dün <span class="o-block is-caught" data-probe="lyric.earlierBlock" data-c><span class="o-word" data-probe="lyric.earlierWord">kargoyu</span></span></p>
  <p class="o-lyric-line is-current" data-probe="lyric.current">Yarın <span class="o-block is-caught" data-probe="highlight" data-c><span class="o-word" data-probe="highlight.word">annemi arayacağım</span></span> <span class="o-word" data-probe="lyric.word">bir de</span></p></div></div>
<div class="o-lyric is-shifted" data-probe="lyric.shifted"></div><div class="o-lyric is-dim" data-probe="lyric.dim"></div><div class="o-lyric is-gone" data-probe="lyric.gone"></div><div class="o-stage-past" data-probe="stage.pastOff"></div><p class="o-listen-hint" data-probe="stage.listenHint">dinliyorum</p><p class="o-say o-stage-say is-on" data-probe="stage.say">İkisini bugüne koydum.</p><p class="o-stage-hint is-on" data-probe="stage.hint">Dinlemeyi durdurdum.</p>
<div class="o-heard"><div class="o-heard-row" data-probe="heard.row" data-c><i class="o-mark-dot"></i><span class="o-heard-title" data-probe="heard.title">Annemi ara</span><span class="o-heard-where" data-probe="heard.where">bugün</span></div></div>
<div class="o-stage-past is-on" data-probe="stage.past"><div class="o-stage-past-inner"><p class="o-ex-day" data-probe="ex.day">Dün</p><div class="o-ex"><p class="o-ex-said" data-probe="ex.said"><span class="o-block is-caught" data-probe="ex.block" data-c><span class="o-word" data-probe="ex.word">Kargoyu aldım.</span></span></p><p class="o-ex-line" data-probe="ex.line"><b data-probe="ex.lineTime">18:05</b> İkisini kapattım.</p><div class="o-ex-rows"><div class="o-heard-row" data-probe="ex.row" data-c><i class="o-mark-dot"></i><span class="o-heard-title">Kargoyu al</span><span class="o-heard-where">bitti</span></div></div></div>
  <div class="o-wait-tail"><span class="o-wait-botslot"></span><div class="o-wait-text"><p class="o-wait-say" data-probe="wait.say">Dinlemeyi durdurdum.</p><p class="o-wait-hint" data-probe="wait.hint">Mikrofona dokun ya da yaz.</p></div></div></div></div>
<div class="o-stage-controls" data-probe="controls"><button class="o-ctl o-ctl-key" data-probe="ctl"></button><button class="o-ctl o-ctl-talk is-on" data-probe="ctl.talkOn"></button><button class="o-ctl o-ctl-key is-on" data-probe="ctl.keyOn"></button></div>
</div>`;

const ROOT_PROBES = `<p class="o-say is-float is-on" data-probe="bot.say">Masayı yarına koydum.</p><p class="o-say is-float" data-probe="bot.sayOff">Masayı yarına koydum.</p>`;

// live elements (the layers themselves): name → [selector, pseudo]
const LIVE = {'header.date': ['.o-date', null], 'header.sentence': ['.o-sentence', null], 'header.sub': ['.o-sub', null], 'header.top': ['.o-top', null], 'flow': ['.o-flow', null], 'bot': ['.o-bot', null], 'stage': ['.o-stage', null], 'home.fade': ['.o-home', null], 'scrim': ['.o-scrim', null], 'stage.veil': ['.o-stage', '::before'], 'room': ['.oli', null]};
const PROPS = ['backgroundColor', 'backgroundImage', 'backgroundSize', 'backgroundPosition', 'backgroundRepeat', 'boxShadow', 'borderTopLeftRadius', 'borderTopRightRadius', 'borderBottomRightRadius', 'borderBottomLeftRadius',
  'filter', 'backdropFilter', 'maskImage', 'opacity', 'color', 'textShadow', 'textDecorationLine', 'textDecorationColor', 'textDecorationThickness', 'width', 'height', 'minHeight', 'paddingTop', 'paddingRight', 'paddingBottom', 'paddingLeft',
  'marginTop', 'marginRight', 'marginBottom', 'marginLeft', 'gap', 'position', 'left', 'top', 'zIndex', 'fontSize', 'fontWeight', 'lineHeight', 'letterSpacing', 'textTransform', 'borderTopWidth', 'borderTopColor', 'outlineWidth', 'transform', 'rotate', 'scale', 'content'];

async function run(page) {
  return page.evaluate(({FLOW_PROBES, POP_PROBES, STAGE_PROBES, ROOT_PROBES, LIVE, PROPS, AREA_A, AREA_B}) => {
    const root = document.querySelector('.sh-phone .oli');
    const add = (host, html) => { const w = document.createElement('div'); w.setAttribute('data-probe-wrap', ''); w.style.cssText = 'position:absolute;left:0;top:0;width:100%;pointer-events:none'; w.innerHTML = html; host.appendChild(w); return w; };
    const wraps = [add(root.querySelector('.o-flow'), FLOW_PROBES), add(root.querySelector('.o-pop'), POP_PROBES), add(root.querySelector('.o-stage'), STAGE_PROBES), add(root, ROOT_PROBES)];
    // the flow wrap must be in normal flow for the flow's own selectors (.o-flow > …): unwrap its children into the flow
    const fw = wraps[0]; [...fw.childNodes].forEach(n => root.querySelector('.o-flow').appendChild(n)); fw.remove();
    // the marks inside probes: draw them as the theme does (core puts the theme's markup in .o-mark-dot.is-drawn)
    const canvas = document.createElement('canvas'); canvas.width = canvas.height = 1; const g = canvas.getContext('2d', {willReadFrequently: true});
    const probe = document.createElement('div'); document.body.appendChild(probe);
    // colour → [r, g, b (0–255), alpha]: the alpha is read from the string and the colour drawn opaque, so a faint
    // colour keeps its exact rgb (a canvas stores premultiplied 8-bit and would lose it)
    const res = s => { probe.style.color = ''; probe.style.color = s; let cs = getComputedStyle(probe).color, al = 1;
      const m4 = cs.match(/^rgba\(\s*([\d.]+),\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)\)$/); if (m4) return [+m4[1], +m4[2], +m4[3], Math.round(+m4[4] * 1000) / 1000];
      const ma = cs.match(/\s\/\s*([\d.]+)\)$/); if (ma) { al = +ma[1]; cs = cs.replace(/\s\/\s*[\d.]+\)$/, ')'); }
      g.clearRect(0, 0, 1, 1); g.fillStyle = '#000'; g.fillStyle = cs; g.fillRect(0, 0, 1, 1); const d = g.getImageData(0, 0, 1, 1).data; return [d[0], d[1], d[2], Math.round(al * (d[3] / 255) * 1000) / 1000]; };
    const CRE = /(rgba?\([^)]*\)|oklab\([^)]*\)|oklch\([^)]*\)|color\((?:[^()]|\([^)]*\))*\)|#[0-9a-fA-F]{3,8}\b)/g;
    const split = s => { const out = []; let d = 0, cur = ''; for (const ch of s) { if (ch === '(') d++; if (ch === ')') d--; if (ch === ',' && !d) { out.push(cur.trim()); cur = ''; } else cur += ch; } if (cur.trim()) out.push(cur.trim()); return out; };
    // a length as pt + % + em (calc(100% - 150px) → {pct: 100, pt: -150}); 'auto' and keywords stay as {kw}
    const len = s => { s = String(s).trim(); const o = {pt: 0, pct: 0, em: 0}; const body = s.replace(/^calc\((.*)\)$/, '$1').replace(/\s+-\s+/g, ' +-').replace(/\s+\+\s+/g, ' +');
      const parts = body.split(/\s+\+/); for (const p of parts) { const m = p.trim().match(/^(-?[\d.]+)(px|%|em|deg)?$/); if (!m) return {kw: s}; o[m[2] === '%' ? 'pct' : m[2] === 'em' ? 'em' : 'pt'] += +m[1]; } return o; };
    const lens = s => (String(s).match(/calc\([^)]*\)|[^\s]+/g) || []).map(len);
    function gradient(s) {
      const m = s.match(/^(repeating-)?(linear|radial)-gradient\((.*)\)$/s); if (!m) return {raw: s};
      const args = split(m[3]); let head = null;
      if (!args[0].match(CRE) || /^(to |\d|-?[\d.]+deg|circle|ellipse|closest|farthest|at )/.test(args[0])) { if (!args[0].match(CRE)) head = args.shift(); }
      const stops = args.map(a => { const c = (a.match(CRE) || [null])[0], rest = c ? a.replace(c, '').trim() : a; return {color: c ? res(c) : null, at: rest ? lens(rest) : []}; });
      const o = {kind: m[2], stops};
      if (m[2] === 'linear') { o.angleDeg = !head ? 180 : /deg/.test(head) ? parseFloat(head) : ({'to top': 0, 'to right': 90, 'to bottom': 180, 'to left': 270}[head] ?? head); }
      else { const [shape, at] = (head || '').split(/\s+at\s+/); o.shape = shape || 'ellipse farthest-corner'; o.size = shape ? lens(shape).filter(x => !x.kw) : []; o.extent = (shape || '').match(/closest-side|closest-corner|farthest-side|farthest-corner/)?.[0] || (o.size.length ? null : 'farthest-corner'); o.at = lens(at || '50% 50%'); }
      return o;
    }
    const shadows = s => !s || s === 'none' ? [] : split(s).map(p => { const c = (p.match(CRE) || [null])[0], rest = p.replace(c || '', '').trim(), inset = /\binset\b/.test(rest), n = rest.replace('inset', '').trim().split(/\s+/).map(parseFloat); return {inset, x: n[0] || 0, y: n[1] || 0, blur: n[2] || 0, spread: n[3] || 0, color: c ? res(c) : null}; });
    const filters = s => !s || s === 'none' ? [] : [...s.matchAll(/([a-z-]+)\(((?:[^()]|\([^)]*\))*)\)/g)].map(m => m[1] === 'drop-shadow' ? Object.assign({op: 'dropShadow'}, shadows(m[2])[0]) : {op: m[1], v: parseFloat(m[2])});
    function read(el, pseudo) {
      const cs = getComputedStyle(el, pseudo || null), b = el.getBoundingClientRect(), R = root.getBoundingClientRect(), o = {};
      PROPS.forEach(p => { o[p] = cs[p]; });
      const layers = o.backgroundImage === 'none' ? [] : split(o.backgroundImage).map(gradient).filter(l => l.raw !== 'none'), sizes = split(o.backgroundSize), poss = split(o.backgroundPosition), reps = split(o.backgroundRepeat);
      layers.forEach((l, i) => { l.layerSize = lens(sizes[i % sizes.length]); l.layerPosition = lens(poss[i % poss.length]); l.repeat = reps[i % reps.length] !== 'no-repeat'; });
      const anc = []; for (let x = el.parentElement; x && x !== document.body; x = x.parentElement) anc.push(...(x.getAttribute('class') || '').split(/\s+/).filter(Boolean));
      return {cls: (el.getAttribute('class') || '') + (pseudo || ''), tag: el.tagName.toLowerCase(), anc: [...new Set(anc)].sort(), rect: pseudo ? null : [b.x - R.x, b.y - R.y, b.width, b.height].map(v => Math.round(v * 100) / 100), ground: res(o.backgroundColor), fills: layers, shadows: shadows(o.boxShadow),
        corners: [o.borderTopLeftRadius, o.borderTopRightRadius, o.borderBottomRightRadius, o.borderBottomLeftRadius].map(parseFloat), filters: filters(o.filter), backdrop: filters(o.backdropFilter),
        mask: o.maskImage === 'none' ? [] : split(o.maskImage).map(gradient), opacity: +o.opacity, text: res(o.color), textShadow: shadows(o.textShadow),
        decoration: o.textDecorationLine === 'none' ? null : {line: o.textDecorationLine, color: res(o.textDecorationColor), thickness: o.textDecorationThickness},
        border: parseFloat(o.borderTopWidth) ? {width: parseFloat(o.borderTopWidth), color: res(o.borderTopColor)} : null,
        size: [o.width, o.height, o.minHeight].map(len), padding: [o.paddingTop, o.paddingRight, o.paddingBottom, o.paddingLeft].map(parseFloat), margin: [o.marginTop, o.marginRight, o.marginBottom, o.marginLeft].map(parseFloat), gap: o.gap,
        origin: o.position === 'absolute' && el.offsetParent !== undefined && !pseudo ? [el.offsetLeft || parseFloat(o.left) || 0, el.offsetTop || parseFloat(o.top) || 0] : null, z: o.zIndex === 'auto' ? null : +o.zIndex,
        font: {size: parseFloat(o.fontSize), weight: +o.fontWeight, lineHeight: o.lineHeight, tracking: o.letterSpacing, transform: o.textTransform}, transform: o.transform === 'none' ? null : o.transform, rotate: o.rotate, scale: o.scale};
    }
    const setArea = slot => root.querySelectorAll('[data-c]').forEach(e => e.style.setProperty('--o-c', `var(--o-tag-${slot})`));
    const drawMarks = slot => root.querySelectorAll('[data-probe-root] .o-mark-dot.is-drawn, [data-probe] .o-mark-dot.is-drawn').forEach(d => { d.innerHTML = `<svg class="kil-mk kil-mk-r" width="25" height="25" viewBox="0 0 24 24"></svg>`; });
    const all = () => { const out = {}; root.querySelectorAll('[data-probe]').forEach(e => { const n = e.dataset.probe; out[n] = read(e); const a = getComputedStyle(e, '::after'), b = getComputedStyle(e, '::before');
      if (a.content !== 'none' && a.content !== 'normal') out[n + '::after'] = read(e, '::after'); if (b.content !== 'none' && b.content !== 'normal') out[n + '::before'] = read(e, '::before'); });
      for (const [n, [sel, ps]] of Object.entries(LIVE)) { const e = sel === '.oli' ? root : root.querySelector(sel) || root.querySelector('[data-probe] ' + sel); if (e) out[n] = read(e, ps); }
      return out; };
    drawMarks(AREA_A); setArea(AREA_A);
    // two marks with the theme's raised and quiet classes, for their drop shadows
    const mk = document.createElement('div'); mk.innerHTML = '<svg class="kil-mk kil-mk-r" data-probe="mark.raised" width="25" height="25"></svg><svg class="kil-mk kil-mk-q" data-probe="mark.quiet" width="25" height="25"></svg>'; root.querySelector('.o-today').appendChild(mk);
    const a = all(); setArea(AREA_B); const b = all(); setArea(AREA_A);
    // which colours follow the area: compare the two reads leaf by leaf
    const dep = {};
    const walk = (x, y, p) => { if (Array.isArray(x) && x.length === 4 && x.every(v => typeof v === 'number') && Array.isArray(y)) { if (x.some((v, i) => Math.abs(v - y[i]) > .5)) dep[p] = true; return; }
      if (x && typeof x === 'object') for (const k of Object.keys(x)) walk(x[k], y && y[k], p + '.' + k); };
    for (const k of Object.keys(a)) walk(a[k], b[k], k);
    root.querySelectorAll('[data-probe-wrap], [data-probe-root]').forEach(e => e.remove()); mk.remove();
    root.querySelectorAll('.o-flow > section.o-dl[data-probe], .o-flow > .o-past-line[data-probe]').forEach(e => e.remove());
    // the bot's static drawing at rest (gradients, shapes, eyes); its per-frame transforms are the rig's channels
    const svg = root.querySelector('.o-bot .o-rig');
    const bot = svg ? {viewBox: svg.getAttribute('viewBox'), defs: [...svg.querySelectorAll('defs > *')].map(d => ({tag: d.tagName, id: d.id.replace(/^oli-rig-\d+-/, ''), attrs: Object.fromEntries([...d.attributes].filter(x => x.name !== 'id').map(x => [x.name, x.value])),
        stops: [...d.querySelectorAll('stop')].map(s => ({offset: +s.getAttribute('offset'), color: res(s.getAttribute('stop-color')), opacity: s.hasAttribute('stop-opacity') ? +s.getAttribute('stop-opacity') : 1})), children: [...d.children].filter(c => c.tagName !== 'stop').map(c => ({tag: c.tagName, attrs: Object.fromEntries([...c.attributes].map(x => [x.name, x.value]))}))})),
      elements: [...svg.querySelectorAll(':scope > :not(defs), :scope g > :not(g)')].filter(e => e.tagName !== 'g').map(e => ({tag: e.tagName, cls: e.getAttribute('class') || '', attrs: Object.fromEntries([...e.attributes].filter(x => x.name !== 'class').map(x => [x.name, x.name === 'fill' && /^url/.test(x.value) ? x.value.replace(/#oli-rig-\d+-/, '#') : x.value]))}))} : null;
    probe.remove();
    return {a, areaDependent: Object.keys(dep).sort(), areas: [AREA_A, AREA_B], bot};
  }, {FLOW_PROBES, POP_PROBES, STAGE_PROBES, ROOT_PROBES, LIVE, PROPS, AREA_A, AREA_B});
}
module.exports = {run};
