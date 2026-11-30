// Prints the contrast check for every world (same code the page uses). Run: node check_gallery.js [round3]
require('./gallery_src/color.js'); require('./' + (process.argv[2] ? process.argv[2] + '_src' : 'gallery_src') + '/worlds.js');
for (const w of WORLDS) { const c = OKC.derive(w), r = OKC.check(c);
  console.log(w.id.padEnd(9), 'mark', r.mark.v.toFixed(1), r.mark.a.padEnd(7), 'name', r.name.v.toFixed(1), 'fg', r.fg.v.toFixed(1), 'fg2', r.fg2.v.toFixed(1), 'fg3', r.fg3.v.toFixed(1), 'dE', r.dmin.toFixed(3), r.pair, r.fail.join(',')); }
for (const w of WORLDS) { const c = OKC.derive(w), st = OKC.states(c);
  console.log('  states', w.id.padEnd(16), 'text', st.text.v.toFixed(1), st.text.k, '| mark', st.mark.v.toFixed(1), st.mark.k, st.mark.a, '| quiet mark', st.quietMark.toFixed(1)); }
