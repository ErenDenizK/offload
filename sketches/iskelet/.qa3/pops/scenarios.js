// Scenario catalogue. Each: {load, setup(L), key (src data-k) or srcSel, openTap(L), top (px below phone top for the src), pre(L)}
const K = k => `[data-k="${k}"]`;
const body = k => `${K(k)} .o-thing-body`;
const openGroup = async (L, n, add) => { if (add) await L.ev(([a]) => window.oli._add('Ev', Array.from({length: a}, (_, i) => 'Ek şey ' + (i + 1))), [add]); await L.settle(900); await L.ev(() => window.oli._open('stack:g:Ev', true)); await L.settle(1400); };
const S = {};
const def = (id, o) => { S[id] = Object.assign({id, load: 'light', top: 200, tapSel: o.key ? body(o.key) : null}, o); };

def('row-quiet', {loads: ['light'], desc: 'simple row, quiet plate (undated, in Today)', key: 'staj'});
def('row-deadline-passed', {desc: 'row with deadline leaf (passed)', key: 'burs'});
def('share-deadline', {desc: 'share with deadline leaf + steps (Fizik)', key: 'share:fizik'});
def('share-donem-closed', {paths: [[1], [2], [2, 1], [3]], desc: 'today share, work closed (Dönem projesi)', key: 'share:donem'});
def('share-donem-open', {paths: [[1], [2, 1], [3]], desc: 'today share, work OPEN (attached)', key: 'share:donem', setup: async L => { await L.tapAt(...await L.centerOf(K('pin:donem#ti'))); await L.settle(1500); }});
def('pin-edge-closed', {desc: 'pinned card edge tap (work pop), work closed', key: 'pin:donem', tapPt: async L => { const r = await L.rect(K('pin:donem')); return [r.x + 2, r.y + 30]; }});
def('piece-full', {paths: [[1], [1, 1]], desc: 'piece in open group, full row (3)', load: 'packed', key: 'dus', setup: L => openGroup(L, 3, 0)});
def('piece-half', {desc: 'piece in open group, half row (6)', load: 'packed', key: 'dus', setup: L => openGroup(L, 6, 3)});
def('piece-square', {desc: 'piece in open group, square (10)', load: 'packed', key: 'x20_0', setup: L => openGroup(L, 10, 7)});
def('piece-square-b', {desc: 'square piece (10), second row of squares', load: 'packed', key: 'x26_3', setup: L => openGroup(L, 10, 7)});
def('waiting-stack', {desc: 'waiting thing inside Bekleyenler (open)', load: 'packed', key: 'bisiklet', setup: async L => { await L.ev(() => window.oli._open('stack:wait', true)); await L.settle(1400); }});
def('waiting-light', {loads: ['light'], desc: 'waiting thing, light day', key: 'pasaport'});
def('later-day', {desc: 'thing inside a later-day stack (open)', load: 'packed', key: 'haftalik', setup: async L => { await L.ev(() => window.oli._open('stack:day:1', true)); await L.settle(1400); }});
def('strip-card', {desc: 'strip card (Fizik)', key: 'dl:fizik', tapSel: K('dl:fizik'), top: null});
def('strip-card-kira', {desc: 'strip card (Kira, area Resmi işler)', key: 'dl:kira', tapSel: K('dl:kira'), top: null});
def('strip-card-donem', {desc: 'strip card (Dönem projesi leaf), strip slid to it', key: 'dl:donem', tapSel: K('dl:donem'), top: null, setup: async L => { const r = await L.ev(() => { const b = [...document.querySelectorAll('.o-dl-bar [data-act="dl-day"]')].find(b => b.textContent.trim().startsWith('Cum')); const r = b.getBoundingClientRect(); return [r.left + r.width / 2, r.top + r.height / 2]; }); await L.tapAt(r[0], r[1]); await L.settle(1500); }});
def('overview', {desc: 'deadline overview (strip label)', srcSel: K('dl:box'), tapSel: '.o-dl-label', top: null, kind: 'rev'});
def('past', {desc: 'past days (last line)', srcSel: '.o-past-line', tapSel: '.o-past-line', top: 300, kind: 'rev'});
def('done-reopen', {desc: 'done row opened (Geri aç)', load: 'packed', key: 'dus', setup: async L => { await openGroup(L, 3, 0); await L.place(K('dus'), 250); await L.tap(`${K('dus')} .o-mark`); await L.settle(1800); }, tapSel: K('dus')});
def('share-done', {desc: 'closed share opened (Hepsi bitti / Geri aç)', key: 'share:donem', setup: async L => { await L.tap(`${K('share:donem')} .o-mark`); await L.settle(2200); }, tapSel: K('share:donem')});
def('light-share-top', {desc: 'share-donem-closed, row near the top', key: 'share:donem', top: 70});
module.exports = {S, K, body, openGroup, def};
