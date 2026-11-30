/* Worlds ("ortam"), round 2. Each: a feeling, why people pick such a look, palette (OKLCH or hex), floor
   (mat 1 flat clay, 2 sand, 5 velvet), light uniforms, its OWN six mark colours, the bot body.
   Light: mode 0 = the skeleton's light unchanged ("Dip ışığı"); mode 1 = diffuse drifting banks (new);
   mode 2 = caustic net (new, dictation 56); below > 0 = a low glow from below (new); think = the skeleton's
   own "one broad pool" uniform held still (existing, so not new). spk = sand speck colours (floor, small). */
(function (G) {
  'use strict';
  const LAGUN_C = {top: '#1d5a62', mid: '#0e2a31', deep: '#040e12', light: '#a6f1e1', glow: '#4f9fc4', ink: '#0f1a1e', surface: '#1e3137', surface2: '#1a2a30', surface3: '#2a3e44',
    fg: '#eef6f1', fg2: '#c7dad6', fg3: '#8ea9a9', fg4: '#678384', on: '#16282d', accent: '#93ddd0', ctl: '#293c42', mklo: '#0e343b',
    creamA: '#f4eddd', creamB: '#ddd3bd', hi: '#ecfaf4', shade: '#020a0e', cshade: '#284448',
    bot: '#efcdb0', botHi: '#f7e6d8', botHi2: '#f2d8c2', botLo: '#cdb097', botSh: '#7f4a34', botEye: '#1c2c30', botBlush: '#e69a8c'};
  const LAGUN_MARKS = {lilac: [.80, .085, 292], butter: [.89, .1, 98], apricot: [.78, .115, 38], sky: [.85, .075, 192], rose: [.79, .085, 356], sand: [.80, .05, 66]};

  G.WORLDS = [
    {id: 'lagun', name: 'Lagün', group: 'çıta', feel: 'Akşam, sığ suyun altı. Nefes vermek gibi.',
      why: 'Okyanus duvar kâğıtları, su sesleri: nefesi yavaşlatır.', mat: 2, u: {sw: 1.42, sc: .78, speed: .98},
      spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_MARKS},

    {id: 'lagun-ag', name: 'Lagün · ışık ağı', group: 'deniz', feel: 'Aynı oda; ışık kumda düzensiz bir ağ çiziyor.',
      why: 'Dikte 56: deniz tabanındaki ışık ağı, kare değil.', mat: 2, u: {sw: .75, sc: 1.0, speed: .9, mode: 2},
      spk: ['#f4ecd8', '#b9efe6'], c: LAGUN_C, marks: LAGUN_MARKS},

    {id: 'erik', name: 'Erik ve kayısı', group: 'deniz', feel: 'Akşam, ılık, tutulmuş. Şimdiki oda; çıta bu.',
      why: 'Sıcak gece modu: göz yormaz, akşamı uzatır.', mat: 1, u: {sw: 1.12, sc: .95, speed: 1.12},
      c: {top: '#5c3651', mid: '#2b1e2c', deep: '#0f0a11', light: '#ffbf9e', glow: '#b58ad6', ink: '#1b151d', surface: '#2e2531', surface2: '#2a2130', surface3: '#3a3040',
        fg: '#f7eee4', fg2: '#ddd0d4', fg3: '#ad9fae', fg4: '#857889', on: '#2d2030', accent: '#f4b08e', ctl: '#37303d', mklo: '#3a1a36',
        creamA: '#f8efe3', creamB: '#e6d9c8', hi: '#fff0e4', shade: '#08040e', cshade: '#50323c',
        bot: '#f4b08e', botHi: '#fadbcc', botHi2: '#f7c6ae', botLo: '#d18d71', botSh: '#8c422c', botEye: '#3b2431', botBlush: '#ec8c8a'},
      marks: {lilac: '#c8acef', butter: '#efd28d', apricot: '#f4b08e', sky: '#a9c4ec', rose: '#eba2ad', sand: '#e3c8a3'}},

    {id: 'derin', name: 'Derin deniz', group: 'deniz', feel: 'Her şeyin çok altında. Buraya hiçbir şey ulaşmıyor.',
      why: 'Derinlik: dünyadan uzak, yalnız ama güvende.', mat: 2, u: {sw: .8, sc: 1.2, speed: .6, mode: 2},
      spk: ['#a9f1ff', '#c9b4ff'],
      s: {top: [.28, .05, 246], mid: [.185, .035, 248], deep: [.1, .025, 250], light: [.82, .075, 205], glow: [.55, .1, 262],
        surfH: 246, surfC: .024, fgH: 220, creamH: 80, accent: [.85, .08, 196], bot: [.85, .045, 62]},
      marks: {lilac: [.78, .1, 302], butter: [.88, .1, 100], apricot: [.79, .11, 40], sky: [.85, .085, 196], rose: [.77, .1, 352], sand: [.82, .04, 80]}},


    /* ---- the grey direction: four different ideas ---- */
    {id: 'gol', name: 'Sisli göl', group: 'gri', feel: 'Sabah göl üstünde sis. Kimse henüz bir şey istemiyor.',
      why: 'Düşük uyarımlı gri modlar; sisli göl fotoğrafları sakinlik için seçiliyor.', mat: 5, u: {sw: 1.0, sc: 1.0, speed: .55, mode: 1},
      s: {top: [.43, .028, 232], mid: [.275, .02, 230], deep: [.15, .014, 232], light: [.93, .022, 90], glow: [.8, .06, 55],
        surfH: 232, surfC: .016, fgH: 85, creamH: 85, accent: [.85, .065, 58], bot: [.885, .02, 80]},
      marks: {lilac: [.78, .072, 300], butter: [.875, .078, 95], apricot: [.8, .088, 54], sky: [.81, .062, 226], rose: [.76, .08, 2], sand: [.83, .05, 140]}},

    {id: 'yagmur', name: 'Yağmur', group: 'gri', feel: 'İçeride, lamba yanık; dışarıda yağmur. Dünya bir süre beklemede.',
      why: 'Yağmur sesiyle odaklanma; içerisi sıcak, dışarısı serin.', mat: 2, u: {sw: .85, sc: .48, speed: 1.2},
      spk: ['#d9e4ef', '#f1d6a8'],
      s: {top: [.37, .032, 248], mid: [.245, .022, 250], deep: [.14, .016, 250], light: [.88, .035, 232], glow: [.78, .1, 66],
        surfH: 250, surfC: .02, fgH: 85, creamH: 85, accent: [.83, .09, 70], bot: [.84, .045, 70]},
      marks: {lilac: [.77, .1, 298], butter: [.885, .1, 96], apricot: [.78, .115, 44], sky: [.81, .085, 222], rose: [.76, .1, 2], sand: [.83, .045, 82]}},

    {id: 'kar', name: 'Kar gecesi', group: 'gri', feel: 'Ay ışığında kar. Her şey örtülmüş, ses yok.',
      why: 'Kış manzaraları: sessizlik, her şeyin durduğu an.', mat: 2, u: {sw: .75, sc: 2.1, speed: .38},
      spk: ['#f4f7ff', '#c9d8ff'],
      s: {top: [.41, .045, 256], mid: [.255, .035, 260], deep: [.14, .028, 262], light: [.95, .025, 240], glow: [.74, .07, 282],
        surfH: 258, surfC: .024, fgH: 250, creamH: 240, accent: [.9, .04, 235], bot: [.93, .012, 80], over: {fg: [.965, .008, 240]}},
      marks: {lilac: [.78, .095, 302], butter: [.88, .095, 92], apricot: [.78, .105, 40], sky: [.83, .07, 228], rose: [.76, .1, 354], sand: [.8, .028, 70]}},

    {id: 'inci', name: 'İnci şafağı', group: 'gri', feel: 'Güneş doğmadan önceki gri. İnce, pembe bir başlangıç.',
      why: 'Şafak tonları: acele etmeden başlamak.', mat: 5, u: {sw: .85, sc: 1.4, speed: .45, mode: 1},
      s: {top: [.43, .032, 345], mid: [.275, .02, 330], deep: [.15, .014, 320], light: [.92, .05, 45], glow: [.78, .05, 300],
        surfH: 330, surfC: .016, fgH: 70, creamH: 70, accent: [.86, .065, 45], bot: [.88, .035, 35]},
      marks: {lilac: [.81, .072, 302], butter: [.9, .075, 96], apricot: [.83, .085, 58], sky: [.83, .06, 238], rose: [.77, .085, 0], sand: [.81, .045, 150]}},

    /* ---- the warm direction: four different ideas ---- */
    {id: 'kor', name: 'Kül altında kor', group: 'sıcak', feel: 'Ateş küllenmiş, alttan ılık. Bakman gereken bir şey yok.',
      why: 'Şömine videoları: güvende olma, bitmiş bir gün.', mat: 1, u: {sw: .7, sc: 1.25, speed: .45, mode: 1, below: 1},
      s: {top: [.31, .012, 60], mid: [.225, .014, 50], deep: [.17, .04, 42], light: [.8, .12, 55], glow: [.64, .15, 38],
        surfH: 55, surfC: .016, fgH: 75, creamH: 78, accent: [.8, .12, 58], bot: [.86, .03, 75]},
      marks: {lilac: [.76, .075, 305], butter: [.87, .095, 90], apricot: [.78, .12, 50], sky: [.79, .065, 238], rose: [.73, .09, 2], sand: [.80, .03, 80]}},

    {id: 'col', name: 'Çöl gecesi', group: 'sıcak', feel: 'Gökyüzü serin, kum hâlâ günün sıcağını tutuyor. Geniş, sessiz.',
      why: 'Çöl ve yıldız gecesi: büyük bir sessizliğin içinde küçük ve rahat olmak.', mat: 2, u: {sw: .95, sc: 1.6, speed: .5, below: .55},
      spk: ['#f3f1ff', '#ffe2b0'],
      s: {top: [.32, .06, 285], mid: [.245, .035, 330], deep: [.2, .04, 52], light: [.88, .05, 80], glow: [.7, .1, 55],
        surfH: 35, surfC: .02, fgH: 75, creamH: 78, accent: [.84, .09, 72], bot: [.84, .06, 70], mkloH: 330},
      marks: {lilac: [.76, .1, 300], butter: [.88, .1, 92], apricot: [.78, .12, 46], sky: [.8, .08, 236], rose: [.73, .1, 356], sand: [.80, .045, 75]}},

    {id: 'toprak', name: 'Pişmiş toprak', group: 'sıcak', feel: 'Güneş batmış, duvar hâlâ ılık. Akdeniz akşamı, acelesiz.',
      why: 'Toprak ve kil tonları: elle tutulur, insana yakın.', mat: 1, u: {sw: 1.0, sc: 1.15, speed: .8, warm: .2},
      s: {top: [.4, .075, 48], mid: [.27, .045, 42], deep: [.155, .028, 40], light: [.88, .08, 72], glow: [.66, .1, 44],
        surfH: 42, surfC: .026, fgH: 78, creamH: 82, accent: [.86, .085, 92], bot: [.87, .03, 88]},
      marks: {lilac: [.76, .08, 302], butter: [.88, .1, 98], apricot: [.8, .11, 56], sky: [.8, .07, 226], rose: [.76, .09, 2], sand: [.80, .06, 140]}},

    {id: 'lamba', name: 'Lamba ışığı', group: 'sıcak', feel: 'Gece masa lambası. Sadece sen ve sayfa.',
      why: 'Sepya okuma modu, gece ışığı: mavi yok, göz rahat, dikkat tek yerde.', mat: 1, u: {sw: .55, sc: 1.2, speed: .5, think: .85},
      s: {top: [.3, .04, 62], mid: [.21, .025, 60], deep: [.13, .015, 60], light: [.88, .11, 76], glow: [.6, .08, 52],
        surfH: 64, surfC: .02, fgH: 82, creamH: 86, accent: [.84, .1, 76], bot: [.86, .05, 82]},
      marks: {lilac: [.76, .085, 300], butter: [.86, .1, 92], apricot: [.79, .1, 52], sky: [.79, .07, 232], rose: [.73, .09, 4], sand: [.80, .06, 148]}},

    /* ---- others ---- */
    {id: 'mavi', name: 'Mavi saat', group: 'diğer', feel: 'Güneş yeni battı, gök çivit, ufuk şeftali. Gün bitti, bırakabilirsin.',
      why: 'Alacakaranlık fotoğrafları: günün kapandığını gösterir.', mat: 1, u: {sw: 1.05, sc: 1.0, speed: .9},
      s: {top: [.39, .07, 278], mid: [.255, .048, 276], deep: [.14, .03, 276], light: [.88, .07, 55], glow: [.68, .1, 292],
        surfH: 276, surfC: .03, fgH: 75, creamH: 75, accent: [.84, .08, 55], bot: [.85, .07, 55]},
      marks: {lilac: [.8, .085, 305], butter: [.89, .09, 96], apricot: [.8, .1, 48], sky: [.84, .07, 212], rose: [.76, .095, 6], sand: [.83, .04, 80]}},

    {id: 'orman', name: 'Orman gölgesi', group: 'diğer', feel: 'Yaz öğlesi ağaçların altı. Serin, yere basan.',
      why: 'Doğa temaları: toprak, gölge, nefes alan yeşil.', mat: 5, u: {sw: 1.25, sc: .8, speed: .45, mode: 1, dap: .8},
      s: {top: [.36, .05, 152], mid: [.24, .033, 160], deep: [.13, .02, 165], light: [.9, .085, 112], glow: [.66, .06, 178],
        surfH: 160, surfC: .018, fgH: 95, creamH: 92, accent: [.86, .09, 112], bot: [.86, .04, 88]},
      marks: {lilac: [.78, .085, 302], butter: [.88, .1, 92], apricot: [.79, .11, 50], sky: [.8, .07, 236], rose: [.75, .09, 0], sand: [.82, .042, 70]}},

    {id: 'bahce', name: 'Gece bahçesi', group: 'diğer', feel: 'Yaz gecesi bahçede. Yasemin kokusu, ılık hava.',
      why: 'Gece bahçesi: yorgunluğun güzel bittiği yer.', mat: 5, u: {sw: .9, sc: 1.3, speed: .55, mode: 2},
      s: {top: [.34, .035, 212], mid: [.225, .028, 200], deep: [.13, .02, 190], light: [.95, .045, 95], glow: [.68, .07, 150],
        surfH: 205, surfC: .018, fgH: 90, creamH: 90, accent: [.92, .05, 95], bot: [.92, .025, 95]},
      marks: {lilac: [.79, .09, 305], butter: [.9, .09, 96], apricot: [.79, .1, 48], sky: [.82, .07, 240], rose: [.78, .09, 0], sand: [.8, .05, 150]}}
  ];
})(typeof window !== 'undefined' ? window : globalThis);
