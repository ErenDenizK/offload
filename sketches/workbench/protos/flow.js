/* Prototype: flow — the current adaptive flow from sketch 02, ported to the kit.
   Changes while porting: tap opens (P4), only the left mark completes, a finished
   thing settles into a done line in place (P6), the fixed schedule is shape (P1). */
OL.proto({
  id: 'flow',
  title: 'Akış (şimdiki)',
  question: 'Şimdiki akış, dokunma kuralı netleşince elde nasıl hissettiriyor?',
  note: `<p>Üçüncü turdaki uyumlu akış, kitle yeniden kuruldu. Görsel dil hâlâ bilerek boş. Bu bir karşılaştırma noktası: yeni prototipler bunun yanında duruyor.</p>
<p>Taşırken dört şeyi değiştirdim. <b>Dokunmak açıyor,</b> yalnızca soldaki işaret bitiriyor. <b>Biten şey kaybolmuyor,</b> olduğu yerde ince bir satıra dönüyor ve dokununca geri geliyor. <b>Dersler ve randevular iş değil,</b> kesik çizgili, işaretsiz satırlar. <b>Bot sahnede sol üstte,</b> ilk satırla aynı hizada duruyor.</p>
<p>Denemek için: dolu haftada bota dokun, konuş, anlaşılanları gör, botun seni gezdirmesini izle. Sonra bir kez daha dokun, iki şeyi sesle kapat.</p>`,
  ask: [
    {id: 'flow-1', q: 'Dokununca açılması, soldaki işaretle bitmesi elinde doğal geldi mi? Nerede tereddüt ettin?'},
    {id: 'flow-2', q: 'Dolu haftada bugünün kendisi hâlâ uzun. Bugün de kendi içinde katlanmalı mı (örneğin küçük işler tek satırda "6 küçük iş"), yoksa bugün her zaman açık mı kalmalı?'}
  ],
  css: `
.p-flow .home{position:absolute;inset:0;display:flex;flex-direction:column}
.p-flow .scroll{flex:1;min-height:0;overflow-y:auto;overscroll-behavior:contain;display:flex;flex-direction:column;gap:6px;padding-block:22px 120px;scrollbar-width:none}
.p-flow .scroll::-webkit-scrollbar{display:none}
.p-flow .sec{display:flex;flex-direction:column;gap:8px}
.p-flow .dblock{display:flex;flex-direction:column;gap:8px}
.p-flow .dblock.fresh{animation:pf-open .3s var(--ease)}
@keyframes pf-open{from{opacity:0;transform:translateY(-4px)}}
.p-flow .day{border-top:1px solid var(--line);padding-block:4px;margin-top:6px}
.p-flow .dayline{display:flex;align-items:center;gap:10px;width:100%;min-height:44px}
.p-flow .dayline .lab{flex:none;width:76px;color:var(--fg-2);font-size:13px;letter-spacing:0}
.p-flow .dayline .sum{flex:1;min-width:0;display:flex;align-items:center;gap:5px;color:var(--fg-3);font-size:13px;white-space:nowrap;overflow:hidden;transition:opacity .25s}
.p-flow .dayline .sum .tag{width:9px;height:9px}.p-flow .dayline .sum .k-block{width:14px}
.p-flow .dayline .sum b{font-weight:500;overflow:hidden;text-overflow:ellipsis;margin-left:4px}
.p-flow .dayline .sum em{font-style:normal;flex:none;color:var(--fg-4)}
.p-flow .dayline .cv{color:var(--fg-3);font-size:12px;transition:transform .3s var(--ease)}
.p-flow .day.open .cv{transform:rotate(90deg)}
.p-flow .day.open{padding-bottom:12px}.p-flow .day.open .dayline .sum{opacity:0}
.p-flow .end{text-align:center;padding-top:18px;color:var(--fg-3);font-size:13px;align-self:center;padding-inline:8px}
.p-flow .nav{position:absolute;left:0;right:0;bottom:0;display:flex;align-items:center;justify-content:space-between;padding-block:12px 16px;background:var(--ink)}
.p-flow .kb{font-size:14px;font-weight:650;color:var(--fg-2);background:var(--raise-2);border:1px solid var(--line);border-radius:22px;padding:12px 16px}
`,
  variants: [{
    id: 'a',
    name: 'Uyumlu akış',
    bet: 'Tek bir akış her yüke uyar: büyüklük anlam taşır, uzak günler tek satıra iner, bot değişikliği yerinde gösterir.',
    plus: [
      'Netlik: bugün, teslimi olan iş ve bölünmüş iş tek bakışta ayrılıyor.',
      'Bot turu, neyin nereye gittiğini kaçırmamanı sağlıyor.',
      'Artık bir dokunuş tek anlama geliyor: açmak.'
    ],
    minus: [
      'Sayfa hâlâ yalnızca aşağı doğru büyüyor.',
      'Cuma teslimi olan iş, plan günü yoksa Cuma satırında yaşıyor (P2 ile çelişiyor).',
      'Biten satırlar dolu günde birikiyor.'
    ],
    pins: {
      over: {t: 'Genel bakış', b: 'Ekranın üstü işlere değil, duruma ait. Hafif günde yüksek ve ferah, dolu günde kısalıyor ama hiç kaybolmuyor. Cümle iki soruya cevap veriyor: bugün bende ne var, gerisi güvende mi.', d: 'Dolu günde burada "sıradaki şey" de yazmalı mı? Şimdilik yalnızca çakışmayı söylüyor.'},
      shape: {t: 'Günün şekli', b: 'Dersler ve randevular iş değil (P1). Yapsan da yapmasan da geçiyorlar, o yüzden işaretleri yok ve tiklenmiyorlar. Kesik çizgili, sessiz satırlar. Aynı saatte iki şey varsa ikisi de sarı kenar alıyor, kırmızı yok.', d: 'Şekil işlerin arasında saat sırasıyla mı durmalı, yoksa ayrı bir rayda mı? Gruplama prototipi bunu soruyor.'},
      timed: {t: 'Saati olan iş', b: 'Kendi seçtiğin bir zaman bloğu, örneğin akşam Coffs\'ta çalışmak. Bu bir iş, o yüzden solunda işareti var. Şekilden farkı düz kenarı.', d: ''},
      card: {t: 'Teslimi olan iş', b: 'Teslim tarihi, alt adımı ya da açıklaması olan iş büyük bir kart. Gövdeye dokununca açılıyor, soldaki işarete dokununca bitiyor. Bir dokunuş artık iki anlama gelmiyor (P4).', d: 'Kart alttan açılan bir yüzeyle açılıyor. Yerinde açılması daha mı doğru? Dokunma prototipi bunu deniyor.'},
      plan: {t: 'Bölünmüş iş', b: '20 saatlik iş günlere bölünmüş duruyor. Çubukta her parça bir gün: dolu olanlar bitti, parlak olan bugünün payı. Aynı iş ilerideki günlerde ince noktalı bir satır olarak tekrar görünüyor, böylece o günün yükü de dürüst kalıyor.', d: 'Bu çubuk yeterince okunuyor mu, yoksa "bugün 3 saat" cümlesi tek başına yeter mi?'},
      pill: {t: 'Küçük şeyler küçük görünür', b: 'Duş, market, çamaşır. Yarım genişlikte küçük haplar. Soldaki işaretle bitiyor, gövdesine dokununca yalnızca başlığı ve dört eylemi olan küçük bir görünüm açılıyor.', d: 'Büyüklüğe uygulama karar veriyor. Yanlış karar verirse sen nasıl düzeltirsin? Henüz cevabım yok.'},
      mark: {t: 'Bitirme yeri', b: 'Her boyutta aynı yerde, en solda. Görünen işaret küçük ama parmak için 44 noktalık bir alanı var. Bitirmenin başka yolu yok, bu yüzden yanlışlıkla bitirmek zor.', d: 'Hapta işaretle gövde birbirine çok yakın. Telefonda dene, ıskalıyor musun?'},
      done: {t: 'Biten şey', b: 'Kaybolmuyor, olduğu yerde ince ve sessiz bir satıra dönüşüyor (P6). Üstü çizili değil, yalnızca sönük. Yanlışlıkla bitirdiysen dokun, geri gelir. Gün kapanınca geçmişe gidecek.', d: 'Dolu günde biten satırlar birikince sayfa yine uzuyor. Belki bir süre sonra tek satırda toplanmalı: "üç şey bitti".'},
      sheet: {t: 'Açılan şey', b: 'Yalnızca sahip olduğu şeyleri gösteriyor, artı tek sıra eylem: Bugün, Sonra, Bitti, Vazgeç (P5). Duş gibi küçük bir şeyde yalnızca başlık ve eylemler var. Bugün ya da Sonra deyince bot şeyin gittiği yere uçuyor.', d: 'Vazgeç ile Bitti yan yana. İkisi de son, ama biri dürüst bir "istemiyorum". Aynı ağırlıkta durmaları doğru mu?'},
      day: {t: 'İlerideki günler', b: 'Akış burada uyum sağlıyor. Yakın gün açık, uzak gün tek satır: kaç şey var, ilk ikisinin adı ve o günün kaç dersi olduğu. Dokununca açılır. Bot bir şey eklediğinde ilgili günü kendisi açıp seni oraya götürüyor.', d: '"Bu hafta" diye bir ara başlık koymadım, günler doğrudan sıralanıyor. Eksikliğini hissediyor musun?'},
      end: {t: 'Sonu olan kaydırma', b: 'Kaydırma var ama sonsuz değil. En altta "Hepsi bu" yazıyor, altta gizli bir şey kalmadığını biliyorsun.', d: ''},
      kb: {t: 'Yaz', b: 'Konuşamadığın yerler için ikinci kapı. Aynı sahneye açılacak, bu turda çizilmedi.', d: 'Diğer yol: botu basılı tutmak klavyeyi açar ve bu düğme tamamen kalkar. Konuşma prototipi bunu soruyor.'},
      bot: {t: 'Bot', b: 'Dinlerken yakaladığı yerleri kendi cümlenin içinde işaretliyor. "Aldım" demek yerine kısa bir cümle kuruyor. İşleri yerine koyarken sayfayı kaydırıp her birini sana gösteriyor. Sahnede artık köşede değil, sol üstte, ilk satırla aynı hizada.', d: 'Botun görünüşü ayrı bir turun konusu, burada bilerek beyaz bir daire.'}
    },

    mount(root, ctx){
      const {wait, num, cap, DAY, SHORT, tag, esc} = OL;
      const D = OL.data, q = s => root.querySelector(s);
      root.innerHTML = '<div class="home"></div>';
      const home = q('.home');
      const bot = OL.bot(root); bot.el.dataset.pin = 'bot';
      const stage = OL.stage(root, bot);
      const S = {load: ctx.load, items: [], open: {}, arriving: new Set(), fresh: new Set(), freshDay: null, dumps: 0, busy: false, sheet: null, gen: 0};
      const STALE = {};

      const dayOf = i => i.plan ?? i.due ?? 9;
      const live = () => S.items.filter(i => !i.dropped);
      const on = d => live().filter(i => dayOf(i) === d);
      const left = d => on(d).filter(i => !i.done);
      const open = () => live().filter(i => !i.done);
      const kind = i => i.h ? 'row' : (i.k === 'due' || i.parts.length || i.subs.length || i.desc) ? 'card' : 'pill';
      const cls = i => (S.arriving.has(i.id) ? ' arriving' : '') + (S.fresh.has(i.id) ? ' landed' : '');
      const sc = () => q('.scroll');
      const find = id => S.items.find(i => i.id === id);

      function clashAt(){
        const hs = D.shape(0, S.load).map(e => e.h).concat(left(0).filter(i => i.h).map(i => i.h));
        return hs.find((h, n) => hs.indexOf(h) !== n) || '';
      }
      function overview(){
        const t = left(0).length, h = open().length - t, clash = clashAt();
        let sub = h ? `${cap(num(h))} şey daha bende.` : 'Başka bir şey tutmuyorum.';
        if (clash) sub += ` ${clash}'de iki şey çakışıyor.`;
        return `<header class="over pad" data-pin="over" style="--oh:${t > 5 ? 30 : 40}%"><p class="date">Cumartesi, 28 Kasım</p><h1>${t ? `Bugün ${num(t)} şey sende.` : 'Bugün sende bir şey yok.'}</h1><p class="sub">${sub}</p></header>`;
      }

      // forms
      const done = i => OL.doneLine(i, S.fresh.has(i.id)).replace('<button ', '<button data-pin="done" ');
      const shapeRow = (e, clash) => `<div class="it row shape${e.h === clash ? ' clash' : ''}" data-pin="shape"><span class="mark">${tag({k: 'fixed', c: e.c})}</span><span class="body"><span class="h">${e.h}</span><span class="t">${esc(e.t)}</span><span class="m">${e.end}</span></span></div>`;
      function row(i, clash){
        if (i.done) return done(i);
        const mk = i.k === 'fixed' ? `<span class="mark">${tag(i)}</span>` : OL.mark(i);
        return `<div class="it row${i.h === clash ? ' clash' : ''}${cls(i)}" data-id="${i.id}" data-pin="${i.k === 'fixed' ? 'shape' : 'timed'}">${mk}<button class="body" data-open="${i.id}"><span class="h">${i.h}</span><span class="t">${esc(i.t)}</span>${i.m ? `<span class="m">${esc(i.m)}</span>` : ''}</button></div>`;
      }
      function card(i){
        if (i.done) return done(i);
        const meta = [i.m, i.subs.length && `${i.subs.length} adım`].filter(Boolean).join(' · ');
        const plan = i.parts.length ? `<span class="plan" style="--c:var(--${i.c})"><span class="did" style="--f:${i.doneHours}">bitti ${i.doneHours}s</span>${i.parts.map(([d, h]) => `<span class="${d === 0 ? 'now' : ''}" style="--f:${h}">${SHORT[d]}${d === 0 ? ' ' + h + 's' : ''}</span>`).join('')}</span>` : '';
        return `<div class="it card${cls(i)}" data-id="${i.id}" data-pin="${i.parts.length ? 'plan' : 'card'}">${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${meta ? `<span class="m">${esc(meta)}</span>` : ''}${plan}</button></div>`;
      }
      const pill = i => i.done ? done(i) : `<div class="it pill${cls(i)}" data-id="${i.id}" data-pin="pill">${OL.mark(i)}<button class="body" data-open="${i.id}"><span class="t">${esc(i.t)}</span>${i.m ? `<span class="m">${esc(i.m)}</span>` : ''}</button></div>`;
      const partsOn = d => d === 0 ? [] : open().filter(i => i.parts.some(x => x[0] === d));

      function block(d){
        const its = on(d), clash = d === 0 ? clashAt() : '';
        const timed = its.filter(i => kind(i) === 'row').map(i => ({h: i.h, html: row(i, clash)}))
          .concat(D.shape(d, S.load).map(e => ({h: e.h, html: shapeRow(e, clash)})))
          .sort((a, b) => a.h.localeCompare(b.h)).map(x => x.html).join('');
        const parts = partsOn(d).map(i => { const p = i.parts.find(x => x[0] === d); return `<button class="it row part" data-open="${i.id}"><span class="mark">${tag(i)}</span><span class="body"><span class="t">${esc(i.t)}</span><span class="m">${p[1]} saat</span></span></button>`; }).join('');
        const cards = its.filter(i => kind(i) === 'card').map(card).join('');
        const pills = its.filter(i => kind(i) === 'pill');
        return timed + cards + parts + (pills.length ? `<div class="pills">${pills.map(pill).join('')}</div>` : '');
      }
      const isOpen = d => d in S.open ? S.open[d] : (d === 1 && left(1).length <= 3 && open().length < 12);
      function daySec(d){
        const all = left(d).concat(partsOn(d));
        if (!all.length && !on(d).length) return '';
        const names = all.slice(0, 2).map(i => (i.h ? i.h + ' ' : '') + i.t).join(', ') + (all.length > 2 ? ` +${all.length - 2}` : '');
        const classes = D.shape(d, S.load).length, o = isOpen(d);
        return `<section class="sec pad day${o ? ' open' : ''}" data-d="${d}"><button class="dayline" data-day="${d}" data-pin="day"><span class="lab">${DAY[d]}</span><span class="sum">${all.map(i => tag(i)).join('')}<b>${esc(names || 'bitti')}</b>${classes ? `<em>· ${num(classes)} ders</em>` : ''}</span><span class="cv">›</span></button>${o ? `<div class="dblock${S.freshDay === d ? ' fresh' : ''}">${block(d)}</div>` : ''}</section>`;
      }
      function render(keep){
        const top = sc() ? sc().scrollTop : 0;
        home.innerHTML = `<div class="scroll">${overview()}<section class="sec pad">${block(0) || '<p class="lab">Bugün için bir şey yok.</p>'}</section>${[1, 2, 3, 4, 5, 6, 9].map(daySec).join('')}<p class="end" data-pin="end">Hepsi bu.</p></div>
          <nav class="nav pad"><button class="kb" data-kb data-pin="kb">Yaz</button><div class="bot-home"></div></nav>`;
        if (keep) sc().scrollTop = top;
        const m = home.querySelector('.mark[data-done]'); if (m) m.dataset.pin = 'mark';
        S.fresh.clear(); S.freshDay = null;
        if (!S.busy) bot.home(q('.bot-home'));
      }
      const check = g => { if (g !== S.gen) throw STALE; };

      // finishing, bringing back, dropping
      async function complete(id){
        const i = find(id); if (!i || i.done) return;
        const e = q(`.it[data-id="${id}"]`); if (e) e.classList.add('settling');
        await wait(260);
        i.done = true; i.subs.forEach(s => s.done = true); S.fresh.add(id); render(true);
      }
      function undo(id){ const i = find(id); if (!i) return; i.done = false; S.fresh.add(id); render(true); }
      async function drop(id){
        const i = find(id); const e = q(`.it[data-id="${id}"]`); if (e) e.classList.add('going');
        await wait(360); i.dropped = true; render(true);
        OL.toast(root, 'Vazgeçtin. Kaydını tutuyorum.');
      }
      // move a thing to another day: the bot flies to where it went (P7)
      async function move(id, plan){
        const i = find(id), g = S.gen; i.plan = plan;
        const d = dayOf(i); if (d) { if (!isOpen(d)) S.freshDay = d; S.open[d] = true; }
        S.busy = true; S.arriving.add(id); render(true);
        try {
          await OL.tour(root, bot, sc(), [id], e => { e.classList.remove('arriving'); e.classList.add('landed'); }); check(g);
          S.arriving.clear(); S.busy = false; render(true);
          bot.say(d === 0 ? 'Bugüne aldım.' : d === 9 ? 'Sonraya koydum, bende duruyor.' : `${DAY[d]} gününe koydum.`, {at: 'bottom', ms: 2400});
        } catch (x) { if (x !== STALE) throw x; }
      }

      // the opened thing (P5): only what it has, plus one row of actions
      function openThing(id){
        const i = find(id); if (!i) return;
        const d = dayOf(i), acts = [];
        if (d !== 0) acts.push(['today', 'Bugün']);
        if (d === 0 && i.due !== 0) acts.push(['later', 'Sonra']);
        if (i.k !== 'fixed') acts.push(['done', 'Bitti']);
        acts.push(['drop', 'Vazgeç']);
        const meta = [i.h, i.m].filter(Boolean).join(' · ');
        const subs = i.subs.length ? `<div class="sh-subs">${i.subs.map((s, n) => `<button class="sh-sub${s.done ? ' on' : ''}" data-sub="${n}"><span class="mark"><i class="tag"></i></span><span>${esc(s.t)}</span></button>`).join('')}</div>` : '';
        const html = `<div class="sh-head" data-pin="sheet">${tag(i)}<span>${esc(i.t)}</span></div>${meta ? `<p class="sh-meta">${esc(meta)}</p>` : ''}${i.desc ? `<p class="sh-desc">${esc(i.desc)}</p>` : ''}${subs}<div class="acts">${acts.map(([a, t]) => `<button data-act="${a}"${a === 'drop' ? ' class="quiet"' : ''}>${t}</button>`).join('')}</div>`;
        const e = q(`.it[data-id="${id}"]`); if (e) e.classList.add('lit');
        const sh = S.sheet = OL.sheet(root, html, {onClose: () => { if (S.sheet === sh) S.sheet = null; const x = q(`.it[data-id="${id}"]`); if (x) x.classList.remove('lit'); }});
        sh.el.addEventListener('click', async ev => {
          const b = ev.target.closest('[data-act],[data-sub]'); if (!b) return;
          if (b.dataset.sub != null) {
            const s = i.subs[+b.dataset.sub]; s.done = !s.done; b.classList.toggle('on', s.done);
            if (i.subs.every(x => x.done)) { await wait(250); await sh.close(); complete(id); }
            return;
          }
          const a = b.dataset.act; await sh.close();
          if (a === 'done') complete(id);
          else if (a === 'drop') drop(id);
          else if (a === 'today') move(id, 0);
          else if (a === 'later') move(id, null);
        });
      }

      // the two scripted conversations
      async function dump(){
        const g = S.gen; S.busy = true;
        try {
          await stage.open(); check(g);
          await stage.speak(D.SCRIPT_DUMP); check(g);
          await stage.think(1700); check(g);
          const fresh = D.dump();
          await stage.heard(fresh, D.WHEN, "Tamam, beşi de bende. Sticker'a acele koymadım."); check(g);
          await wait(2400); check(g);
          S.items.push(...fresh);
          fresh.forEach(i => { S.arriving.add(i.id); const d = dayOf(i); if (d) S.open[d] = true; });
          render();
          await stage.close(); check(g);
          await OL.tour(root, bot, sc(), fresh.map(i => i.id), e => { e.classList.remove('arriving'); e.classList.add('landed'); }); check(g);
          S.arriving.clear(); S.busy = false; render(true);
          bot.say('Hepsi yerinde.', {at: 'bottom', ms: 2600});
        } catch (x) { if (x !== STALE) throw x; }
      }
      async function batchDone(){
        const g = S.gen, ids = ['l1', 'l2'].filter(id => S.items.some(i => i.id === id && !i.done && !i.dropped));
        S.busy = true;
        try {
          await stage.open(); check(g);
          await stage.speak(D.SCRIPT_DONE); check(g);
          await stage.think(1300); check(g);
          await stage.heard([], null, ids.length ? 'İkisini de kapatıyorum.' : 'Onlar zaten kapalı.'); check(g);
          await wait(1500); check(g);
          await stage.close(); check(g);
          await OL.tour(root, bot, sc(), ids, e => e.classList.add('settling')); check(g);
          ids.forEach(id => { const i = find(id); i.done = true; S.fresh.add(id); });
          S.busy = false; render();
          const n = left(0).length;
          bot.say(n ? `Bugün ${num(n)} şey kaldı.` : 'Bugün için başka bir şey yok.', {at: 'bottom', ms: 2600});
        } catch (x) { if (x !== STALE) throw x; }
      }
      function onBot(){
        if (S.busy) return;
        if (S.sheet) S.sheet.close();
        if (S.dumps === 0) dump();
        else if (S.dumps === 1) batchDone();
        else { bot.nod(); return OL.toast(root, 'Bu eskizde iki cümlem var. Baştan başlatmak için ↺'); }
        S.dumps++;
      }

      function reset(){
        S.gen++;
        root.querySelectorAll('.sheet,.sheet-scrim').forEach(e => e.remove());
        Object.assign(S, {items: D.items(S.load), open: {}, dumps: 0, busy: false, sheet: null});
        S.arriving.clear(); S.fresh.clear();
        stage.el.classList.remove('on'); stage.el.hidden = true;
        bot.state('idle'); bot.hush(); render();
      }

      bot.el.addEventListener('click', onBot);
      home.addEventListener('click', e => {
        if (S.busy) return;
        const t = s => e.target.closest(s); let b;
        if ((b = t('[data-done]'))) return complete(b.dataset.done);
        if ((b = t('[data-undo]'))) return undo(b.dataset.undo);
        if ((b = t('[data-open]'))) return openThing(b.dataset.open);
        if ((b = t('[data-day]'))) { const d = +b.dataset.day; const o = !isOpen(d); S.open[d] = o; if (o) S.freshDay = d; return render(true); }
        if (t('[data-kb]')) return OL.toast(root, 'Klavye, aynı sahneye açılan ikinci kapı. Bu turda çizilmedi.');
      });
      new ResizeObserver(() => { if (!S.busy) bot.home(q('.bot-home')); }).observe(root);
      ctx.onLoad(l => { S.load = l; reset(); });
      reset();
      return {reset};
    }
  }]
});
