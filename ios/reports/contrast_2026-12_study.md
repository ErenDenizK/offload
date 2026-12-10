# Contrast study (§87): before and after (2026-12-10)

**§87 addendum: the lift is now the default** (no flag). Code: `Offload/Theme/Tones.swift`, applied at every place the
app makes a world (the model, its fade, the picker's layers, the environment default, the gallery); the examples'
opacity is `NativeChoices.Settings.dimmed` = 0.6. The sketch (round5.html) and tokens.json still hold the old
tones: when they are lifted there and re-extracted, `Tones.lift` goes to zero. Re-run with the default build: fg3
worst 4.51 (stone), 4.52 (water); no fg3 case under 4.5; the example hours 3.2 to 3.5.

## What the flag does

| World | Tone | Before | After | OKLab lightness | Worst measured case, before → after |
|---|---|---|---|---|---|
| stone | fg3 | #ad9fae | #bbacbc | +0.043 | 3.87 → 4.51 (the date line on the light patch of the texture) |
| water | fg3 | #99b4b4 | #a0bcbc | +0.024 | 4.14 → 4.52 (the overview's hours on the strip card) |
| water | fg2 | #c7dad6 | #cfe2de | +0.024 | 4.72 → 5.09 (the ladder: the lifted fg3 came within 0.22 of fg2) |
| stone | fg2 | #ddd0d4 | unchanged | 0 | 5.34 (0.83 above the lifted fg3) |

Hue and chroma are kept (OKLab a and b unchanged). The steps are computed on the worst grounds the table measured
and land on the palette at every fullness (the world's stops are lifted alike).

The example reminders while reminders are off: opacity 0.4 → 0.6. Their hours go 2.0–2.2 → 3.2–3.5, "Kapat" and
"Sonra" 2.7 → 3.8; the lines themselves 4.5–5.1.

## Item 2 (fourth-tone words) needed no change

The words the first table put in "fg4" are not drawn in the fourth tone:
- the dim work row on the home ("Dönem projesi", "6 gün") is the second tone inside the home's bottom fade
  (`homeFade`: full from 150 pt above the bottom, 40 % at 74 pt); scrolled up it reads at fg2 (5.3+);
- the example reminders are fg and fg3 under the off-state opacity (now 0.6, above).

The fourth tone as a tone carries the day bar's days beyond this week (3.9 to 4.6), as §87 keeps it.

## Item 0 (hide what is in the tree but not drawn) needed no change

A walk of what VoiceOver itself reaches (`-voProbe`, accessibility on in the simulator) shows none of "+0", "·",
"1 saat", the counter under the bot or the closed stack's back copies: the day line is one element ("17:00 Grup
toplantısı, 19:00 Coffs"), a closed stack is one element, the leaves are hidden. XCUI and the audit list merged and
hidden children anyway, which is why they appeared.

## Pictures

`contrast_2026-12/study_<world>_<home|overview|settings.notify>.jpg`: before left, after right, the same crop.

## Not covered

The world picker's other worlds and the first run draw worlds that do not come through `AppModel.world`; under the
flag they show the old tones.

## Table with the flag on

## stone

Tones as drawn: fg #f7eee4, fg2 #ddd0d4, fg3 #bbacbc, fg4 #857889, surface #2e2531, ink #1b151d

### By tone

| Tone | Text as drawn | Darkest ground | Lightest ground | Worst ratio | Best ratio | Line heights (pt) | Under 4.5 | Under 3 | Count |
|---|---|---|---|---|---|---|---|---|---|
| fg | #f7eee4 | #17101a | #554949 | 7.52 | 16.26 | 16, 19, 30, 32, 37, 44, 48, 74 | 0 | 0 | 39 |
| fg2 | #ddd0d4 | #1d0f1e | #5a4e4d | 5.34 | 12.33 | 14, 15, 16, 19, 32, 35, 38, 44, 48 | 0 | 0 | 31 |
| fg3 | #bbacbc | #201623 | #563c50 | 4.51 | 8.11 | 9, 14, 16, 22, 36, 44, 48 | 0 | 0 | 15 |
| fg4 | #857889 | #19131c | #362b35 | 3.28 | 4.59 | 16, 38 | 6 | 0 | 6 |
| other | mixed | #140f17 | #f7eee4 | 1.01 | 16.12 | 9, 10, 14, 15, 16, 17, 19, 20, 38, 54 | 9 | 7 | 28 |

### Every text

| Screen | Text | Tone | Drawn | Ground dark / light | Worst | Line h |
|---|---|---|---|---|---|---|
| home | 1 saat | other | #1d1420 | #1f1521 / #3a303a | 1.01 **<3** | 16 |
| home | 4 | other | #1f1620 | #211721 / #cbc4b9 | 1.01 **<3** | 16 |
| home | · | other | #2c1f2c | #2e202e / #f7eee4 | 1.02 **<3** | 16 |
| home | +0 | other | #2c1f2c | #2f212f / #f7eee4 | 1.03 **<3** | 16 |
| home | 4 | other | #eebda5 | #3b2431 / #e9aa8b | 1.18 **<3** | 17 |
| home | Literatür özeti | other | #423d40 | #140f17 / #211a24 | 1.59 **<3** | 19 |
| home | 1 sa boş | other | #615466 | #231825 / #2c242e | 2.12 **<3** | 15 |
| home | Cmt | fg4 | #857889 | #251d28 / #251d28 | 3.93 *<4.5* | 38 |
| home | Paz | fg4 | #857889 | #251d28 / #251d28 | 3.93 *<4.5* | 38 |
| home | Dönem projesi | fg4 | #877c82 | #1b131d / #221b23 | 4.19 *<4.5* | 16 |
| home | 6 gün | fg4 | #877d82 | #19131c / #221b23 | 4.23 *<4.5* | 16 |
| home | Cumartesi, 28 Kasım | fg3 | #bbacbc | #39263b / #563c50 | 4.51 | 16 |
| home | CUM | fg3 | #b9a9cb | #211722 / #473c4c | 4.76 | 9 |
| home | Okul | other | #d3bded | #504358 / #52455a | 5.21 | 16 |
| home | 5 gün | fg2 | #ddd0d4 | #584b4b / #5a4e4d | 5.34 | 16 |
| home | 23:59 | fg2 | #ddd0d4 | #524559 / #54475b | 5.78 | 16 |
| home | Resmi işler | other | #f1d9a4 | #564a49 / #584c4b | 5.96 | 16 |
| home | BUGÜN | other | #a093a1 | #150f17 / #1a131a | 6.24 | 14 |
| home | Cum | other | #c8acef | #251d28 / #362e37 | 6.62 | 38 |
| home | TESLİMLER | fg3 | #bbacbc | #201623 / #302230 | 6.97 | 44 |
| home | CUM | other | #3b2431 | #e4ab91 / #f9d4c0 | 7.10 | 9 |
| home | TESLİMLER | fg3 | #bbacbc | #221724 / #2b1e2c | 7.35 | 14 |
| home | · | fg3 | #bbacbc | #241926 / #291d2b | 7.46 | 16 |
| home | Kira | fg | #f7eee4 | #504344 / #554949 | 7.52 | 19 |
| home | Fizik lab raporu | fg | #f7eee4 | #4c3f54 / #504358 | 8.01 | 19 |
| home | CMT | other | #2d2030 | #cab0ef / #f5ece1 | 8.06 | 9 |
| home | 22:00 | fg | #f7eee4 | #17101a / #504257 | 8.11 | 16 |
| home | sonrası boş | fg | #f7eee4 | #4d4056 / #504257 | 8.11 | 16 |
| home | Şimdi | fg2 | #ddd0d4 | #2f212f / #3f303e | 8.25 | 16 |
| home | Bgn | fg2 | #ddd0d4 | #251d28 / #362e37 | 8.76 | 38 |
| home | Paz | fg2 | #ddd0d4 | #251d28 / #362e37 | 8.76 | 38 |
| home | Pzt | fg2 | #ddd0d4 | #251d28 / #362e37 | 8.76 | 38 |
| home | Sal | fg2 | #ddd0d4 | #251d28 / #362e37 | 8.76 | 38 |
| home | Çar | fg2 | #ddd0d4 | #251d28 / #362e37 | 8.76 | 38 |
| home | Per | other | #efd28d | #251d28 / #362e37 | 8.91 | 38 |
| home | 28 | other | #1b151d | #c8acef / #f5ece1 | 9.05 | 17 |
| home | 17:00 Grup toplantısı ve 19:00 Coffs. | fg2 | #ddd0d4 | #1d1322 / #392839 | 9.14 | 19 |
| home | 2 sa boş | fg2 | #ddd0d4 | #291d2a / #372836 | 9.25 | 15 |
| home | Grup toplantısı | fg2 | #ddd0d4 | #281b29 / #362735 | 9.37 | 16 |
| home | 3 | other | #1b151d | #cfc0b2 / #f5ece0 | 10.10 | 17 |
| home | Fizik lab raporu bu gece teslim. | fg | #f7eee4 | #231727 / #463045 | 10.35 | 74 |
| home | 3 | fg2 | #ddd0d4 | #251926 / #2a1e2b | 10.65 | 14 |
| home | PER | other | #2d2030 | #f0d490 / #f5ece2 | 10.67 | 9 |
| home | Coffs | fg2 | #ddd0d4 | #1b121f / #1f1522 | 11.82 | 16 |
| home | 14:20 | fg | #f7eee4 | #2b1e2c / #372836 | 12.05 | 16 |
| home | 17:00 | fg | #f7eee4 | #2a1d2b / #342533 | 12.55 | 16 |
| home | 19:00 | fg | #f7eee4 | #1d1321 / #271b29 | 14.36 | 16 |
| overview | 23:59 | fg3 | #bbacbc | #42373c / #463b3f | 4.98 | 16 |
| overview | 23:59 | fg3 | #bbacbc | #3e3345 / #423748 | 5.20 | 16 |
| overview | 17:00 | fg3 | #bbacbc | #3e3345 / #423748 | 5.20 | 16 |
| overview | Teslimler | fg3 | #bbacbc | #302735 / #312836 | 6.55 | 16 |
| overview | bugün | fg3 | #bbacbc | #2a2130 / #2c2331 | 7.00 | 16 |
| overview | 5 gün | fg3 | #bbacbc | #2a2130 / #2a2130 | 7.17 | 16 |
| overview | 6 gün | fg3 | #bbacbc | #2a2130 / #2a2130 | 7.17 | 16 |
| overview | CMT | other | #2d2030 | #caafef / #f6eee2 | 8.00 | 10 |
| overview | CUM | other | #2d2030 | #caafef / #f6eee3 | 8.00 | 10 |
| overview | Kira | fg | #f7eee4 | #42373c / #463b40 | 9.34 | 19 |
| overview | Fizik lab raporu | fg | #f7eee4 | #3e3345 / #423748 | 9.78 | 19 |
| overview | Dönem projesi | fg | #f7eee4 | #3e3345 / #423748 | 9.78 | 19 |
| overview | 28 | other | #1b151d | #d2c4b7 / #f5ede0 | 10.52 | 20 |
| overview | PER | other | #2d2030 | #f0d491 / #f6eee4 | 10.68 | 10 |
| overview | 3 | other | #1b151d | #d5c7b9 / #f6ece0 | 10.84 | 20 |
| overview | 4 | other | #1b151d | #d5c7b9 / #f5ece1 | 10.84 | 20 |
| overview | Üç teslim | fg | #f7eee4 | #2d2433 / #2f2635 | 12.63 | 30 |
| overview | Bugün | fg | #f7eee4 | #2a2130 / #2c2332 | 13.14 | 19 |
| overview | Perşembe | fg | #f7eee4 | #2a2130 / #2a2130 | 13.47 | 19 |
| overview | Cuma | fg | #f7eee4 | #2a2130 / #2a2130 | 13.47 | 19 |
| settings | Buraya bana basılı tutarak da gelebilirsin. | fg2 | #ddd0d4 | #2b212d / #564b58 | 5.52 | 16 |
| settings | Bot | fg3 | #bbacbc | #1d1822 / #29212b | 7.23 | 48 |
| settings | Taş · Erik ve kayısı | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Yok | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Türkçe | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Bu telefonda | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Kapalı | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | 1.0 | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | speech | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Tamam | fg | #faf3e9 | #271926 / #5c3d4e | 8.54 | 44 |
| settings | Ortam | fg2 | #ddd0d4 | #1f1923 / #2c242d | 10.05 | 48 |
| settings | Ses ve dil | fg | #f7eee4 | #392e3e / #3d3141 | 10.68 | 19 |
| settings | Ortam | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Bot | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Verin | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Bildirimler | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Hakkında | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Geliştirici | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Verin | fg2 | #ddd0d4 | #1c1720 / #261e28 | 10.82 | 48 |
| settings | Ayarlar | fg | #f7eee4 | #2d182b / #372035 | 12.89 | 37 |
| settings | Ses ve dil | fg | #f7eee4 | #1c1720 / #271f29 | 13.93 | 48 |
| settings | Bildirimler | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings | Hakkında | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings.bot | Adsız | fg3 | #bbacbc | #392e3e / #3d3241 | 5.63 | 22 |
| settings.bot | Ad vermek zorunda değilsin. Verirsen kendi ad… | fg2 | #ddd0d4 | #251926 / #4a3f48 | 6.70 | 35 |
| settings.bot | Az | fg2 | #ddd0d4 | #241c29 / #3e3342 | 8.00 | 32 |
| settings.bot | Yok | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings.bot | Tamam | fg | #faf3e9 | #271926 / #5c3d4e | 8.54 | 44 |
| settings.bot | Geri | fg2 | #ddd0d4 | #1d0f1e / #351c32 | 10.30 | 44 |
| settings.bot | Claude anahtarı | fg | #f7eee4 | #392e3e / #3d3141 | 10.68 | 19 |
| settings.bot | Adı | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.bot | Ne kadar konuşsun | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.bot | Olağan | fg | #faf3e9 | #201724 / #3e3342 | 10.85 | 32 |
| settings.bot | Bot | fg | #f7eee4 | #2b182b / #372135 | 12.79 | 37 |
| settings.bot | Claude anahtarı | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings.notify | 18:30 | fg4 | #867986 | #312832 / #362b35 | 3.28 *<4.5* | 16 |
| settings.notify | 10:59 | fg4 | #827683 | #2a202b / #2f2630 | 3.38 *<4.5* | 16 |
| settings.notify | Kapat | other | #9d9299 | #302935 / #3f3741 | 3.82 *<4.5* | 16 |
| settings.notify | Sonra | other | #9d9298 | #2f2733 / #3e3640 | 3.87 *<4.5* | 16 |
| settings.notify | 19:00 Coffs, yarım saat sonra. | other | #aaa09e | #251c27 / #352c35 | 5.27 | 19 |
| settings.notify | Şimdi: Dişçiyi ara. | other | #a59c9a | #251d27 / #2b212b | 5.77 | 19 |
| settings.notify | Saati olan şeylerde ve teslimi yaklaşanlarda,… | fg2 | #ddd0d4 | #2c1c2c / #473242 | 7.79 | 35 |
| settings.notify | 15 dk | fg2 | #ddd0d4 | #201926 / #3e3342 | 8.00 | 32 |
| settings.notify | 1 saat | fg2 | #ddd0d4 | #211825 / #3e3342 | 8.00 | 32 |
| settings.notify | Tamam | fg | #faf3e9 | #271926 / #5c3d4e | 8.54 | 44 |
| settings.notify | Geri | fg2 | #ddd0d4 | #1d0f1e / #351c32 | 10.30 | 44 |
| settings.notify | Saatli şeyleri hatırlat | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.notify | Ne kadar önce | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.notify | 30 dk | fg | #f9f3e9 | #211825 / #3e3342 | 10.83 | 32 |
| settings.notify | Bildirimler | fg | #f7eee4 | #2c182c / #372134 | 12.80 | 37 |
| stage | yarın annemi ara | fg3 | #bbacbc | #2a1a29 / #523b4a | 4.68 | 36 |
| stage | shift | other | #ffffff | #232023 / #464446 | 9.65 | 54 |

### In the tree, not drawn

Best ratio under 1.3: nothing of the text shows on the ground (opacity 0, a closed stack's hidden copy,
a layer under another). Left out of the tables above; VoiceOver still finds them.

home:  · Dönem projesi · bugün 3 saat, home: 3 saat, home: Okul

## water

Tones as drawn: fg #eef6f1, fg2 #cfe2de, fg3 #a0bcbc, fg4 #6f898a, surface #003a3e, ink #0f1a1e

### By tone

| Tone | Text as drawn | Darkest ground | Lightest ground | Worst ratio | Best ratio | Line heights (pt) | Under 4.5 | Under 3 | Count |
|---|---|---|---|---|---|---|---|---|---|
| fg | #eef6f1 | #000d12 | #34666f | 5.83 | 17.90 | 16, 19, 30, 32, 37, 44, 48, 54, 74 | 0 | 0 | 40 |
| fg2 | #cfe2de | #001217 | #416153 | 5.09 | 14.18 | 14, 15, 16, 19, 32, 35, 38, 44, 48 | 0 | 0 | 32 |
| fg3 | #a0bcbc | #011218 | #284f48 | 4.52 | 9.46 | 14, 16, 22, 36, 44, 48 | 0 | 0 | 14 |
| fg4 | #6f898a | #00191d | #13393d | 3.22 | 4.79 | 16, 38 | 6 | 0 | 6 |
| other | mixed | #00080c | #f4ecd9 | 1.01 | 14.81 | 9, 10, 14, 15, 16, 17, 19, 20, 38 | 10 | 6 | 26 |

### Every text

| Screen | Text | Tone | Drawn | Ground dark / light | Worst | Line h |
|---|---|---|---|---|---|---|
| home | 4 | other | #000d12 | #000e14 / #c9c2ae | 1.01 **<3** | 16 |
| home | +0 | other | #1a383f | #05191f / #112f38 | 1.13 **<3** | 16 |
| home | 4 | other | #e9cdb7 | #1c2c30 / #e1bca3 | 1.16 **<3** | 17 |
| home | · | other | #1d3e45 | #04181f / #14333b | 1.17 **<3** | 16 |
| home | Literatür özeti | other | #3c494c | #040d12 / #14282f | 1.64 **<3** | 19 |
| home | 1 sa boş | other | #4a6171 | #02141a / #083539 | 2.05 **<3** | 15 |
| home | Cmt | fg4 | #6f898a | #002e32 / #002e32 | 3.91 *<4.5* | 38 |
| home | Paz | fg4 | #6f898a | #002e32 / #002e32 | 3.91 *<4.5* | 38 |
| home | CUM | other | #bb9cca | #000e14 / #334856 | 3.96 *<4.5* | 9 |
| home | Okul | other | #d5acf0 | #395263 / #3c5465 | 4.15 *<4.5* | 16 |
| home | Dönem projesi | fg4 | #778686 | #00191d / #05262a | 4.21 *<4.5* | 16 |
| home | 6 gün | fg4 | #788786 | #021c20 / #08262a | 4.25 *<4.5* | 16 |
| home | Cum | other | #cc93ee | #002e32 / #133e42 | 5.00 | 38 |
| home | 5 gün | fg2 | #cfe2de | #3f5f50 / #416153 | 5.09 | 16 |
| home | Resmi işler | other | #efe185 | #3d5d4f / #3f6051 | 5.25 | 16 |
| home | 23:59 | fg2 | #cfe2de | #3b5364 / #3d5666 | 5.73 | 16 |
| home | BUGÜN | other | #869fa0 | #00080c / #0c1b1f | 6.27 | 14 |
| home | Cumartesi, 28 Kasım | fg3 | #a0bcbc | #06262e / #12363d | 6.43 | 16 |
| home | Kira | fg | #eef6f1 | #385548 / #3d5d4e | 6.64 | 19 |
| home | TESLİMLER | fg3 | #a0bcbc | #011218 / #073438 | 6.69 | 44 |
| home | CMT | other | #02242a | #ce98ee / #f3ead5 | 7.26 | 9 |
| home | TESLİMLER | fg3 | #a0bcbc | #03151b / #122b30 | 7.37 | 14 |
| home | Fizik lab raporu | fg | #eef6f1 | #364d5d / #395263 | 7.45 | 19 |
| home | 22:00 | fg | #eef6f1 | #000d12 / #395163 | 7.54 | 16 |
| home | sonrası boş | fg | #eef6f1 | #364f61 / #395163 | 7.54 | 16 |
| home | 28 | other | #0f1a1e | #cc94ee / #f3ead5 | 7.62 | 17 |
| home | CUM | other | #1c2c30 | #dcbca6 / #f6e2d0 | 8.12 | 9 |
| home | Bgn | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | Paz | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | Pzt | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | Sal | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | Çar | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | Per | fg2 | #cfe2de | #002e32 / #133e42 | 8.68 | 38 |
| home | · | fg3 | #a0bcbc | #011218 / #03171d | 9.10 | 16 |
| home | 3 | other | #0f1a1e | #c7c0a5 / #f3ead5 | 9.70 | 17 |
| home | 14:20 | fg | #eef6f1 | #03161c / #1f4249 | 9.87 | 16 |
| home | 17:00 Grup toplantısı ve 19:00 Coffs. | fg2 | #cfe2de | #01161c / #0f2e35 | 10.66 | 19 |
| home | 3 | fg2 | #cfe2de | #011319 / #112b31 | 11.02 | 14 |
| home | Şimdi | fg2 | #cfe2de | #001319 / #172a2e | 11.08 | 16 |
| home | PER | other | #02242a | #f0da5b / #f4ead6 | 11.55 | 9 |
| home | Fizik lab raporu bu gece teslim. | fg | #eef6f1 | #01181f / #15343a | 12.05 | 74 |
| home | Coffs | fg2 | #cfe2de | #001218 / #091f25 | 12.63 | 16 |
| home | 2 sa boş | fg2 | #cfe2de | #001217 / #0d1e24 | 12.69 | 15 |
| home | Grup toplantısı | fg2 | #cfe2de | #001218 / #071d23 | 12.89 | 16 |
| home | 17:00 | fg | #eef6f1 | #02141a / #0f2a32 | 13.66 | 16 |
| home | 19:00 | fg | #eef6f1 | #011319 / #0d2830 | 14.00 | 16 |
| overview | 23:59 | fg3 | #a0bcbc | #244c45 / #284f48 | 4.52 | 16 |
| overview | 23:59 | fg3 | #a0bcbc | #234551 / #274854 | 4.86 | 16 |
| overview | 17:00 | fg3 | #a0bcbc | #234551 / #274854 | 4.86 | 16 |
| overview | Teslimler | fg3 | #a0bcbc | #06383b / #083a3c | 6.20 | 16 |
| overview | bugün | fg3 | #a0bcbc | #003336 / #023538 | 6.64 | 16 |
| overview | 5 gün | fg3 | #a0bcbc | #003336 / #003336 | 6.82 | 16 |
| overview | 6 gün | fg3 | #a0bcbc | #003336 / #003336 | 6.82 | 16 |
| overview | CMT | other | #02242a | #ce97ee / #f4ecd8 | 7.21 | 10 |
| overview | CUM | other | #02242a | #ce97ee / #f4ecd8 | 7.21 | 10 |
| overview | Kira | fg | #eef6f1 | #244c45 / #285049 | 8.18 | 19 |
| overview | Fizik lab raporu | fg | #eef6f1 | #234551 / #274954 | 8.81 | 19 |
| overview | Dönem projesi | fg | #eef6f1 | #234551 / #274954 | 8.81 | 19 |
| overview | 28 | other | #0f1a1e | #cbc4a7 / #f3ead7 | 10.11 | 20 |
| overview | 3 | other | #0f1a1e | #cec6a9 / #f4ead5 | 10.34 | 20 |
| overview | 4 | other | #0f1a1e | #cec6a9 / #f3ead6 | 10.34 | 20 |
| overview | PER | other | #02242a | #f0da5c / #f4ecd9 | 11.56 | 10 |
| overview | Üç teslim | fg | #eef6f1 | #043639 / #06383b | 11.66 | 30 |
| overview | Bugün | fg | #eef6f1 | #003336 / #023538 | 12.17 | 19 |
| overview | Perşembe | fg | #eef6f1 | #003336 / #003336 | 12.50 | 19 |
| overview | Cuma | fg | #eef6f1 | #003336 / #003336 | 12.50 | 19 |
| settings | Buraya bana basılı tutarak da gelebilirsin. | fg2 | #cfe2de | #152b33 / #445548 | 5.91 | 16 |
| settings | Tamam | fg | #f9f3e5 | #0b2226 / #326063 | 6.35 | 44 |
| settings | Bot | fg3 | #a0bcbc | #012226 / #043236 | 6.88 | 48 |
| settings | Su · Lagün | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | Yok | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | Türkçe | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | Bu telefonda | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | Kapalı | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | 1.0 | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | speech | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings | Ayarlar | fg | #eef6f1 | #0b2d34 / #224f57 | 8.21 | 37 |
| settings | Ortam | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Bot | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Ses ve dil | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Verin | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Bildirimler | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Hakkında | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Geliştirici | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Ortam | fg2 | #cfe2de | #032328 / #073539 | 9.88 | 48 |
| settings | Verin | fg2 | #cfe2de | #002025 / #002f33 | 10.72 | 48 |
| settings | Ses ve dil | fg | #eef6f1 | #002025 / #013034 | 12.95 | 48 |
| settings | Bildirimler | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings | Hakkında | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings.bot | Adsız | fg3 | #a0bcbc | #19414b / #1d454e | 5.17 | 22 |
| settings.bot | Tamam | fg | #f9f3e5 | #0b2226 / #326063 | 6.35 | 44 |
| settings.bot | Az | fg2 | #cfe2de | #0e252d / #1e454f | 7.72 | 32 |
| settings.bot | Yok | fg2 | #cfe2de | #19414b / #1c444e | 7.85 | 16 |
| settings.bot | Geri | fg2 | #cfe2de | #081e24 / #18444a | 7.93 | 44 |
| settings.bot | Ad vermek zorunda değilsin. Verirsen kendi ad… | fg2 | #cfe2de | #061b22 / #2c3f43 | 8.21 | 35 |
| settings.bot | Bot | fg | #eef6f1 | #0b2c33 / #1f4b54 | 8.71 | 37 |
| settings.bot | Olağan | fg | #f9f3e4 | #0c2025 / #1e454f | 9.39 | 32 |
| settings.bot | Adı | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Ne kadar konuşsun | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Claude anahtarı | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Claude anahtarı | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings.notify | 18:30 | fg4 | #688789 | #113439 / #13393d | 3.22 *<4.5* | 16 |
| settings.notify | 10:59 | fg4 | #658486 | #06292d / #0d3135 | 3.45 *<4.5* | 16 |
| settings.notify | Kapat | other | #8aa3a1 | #15383b / #254648 | 3.82 *<4.5* | 16 |
| settings.notify | Sonra | other | #8aa2a1 | #15383a / #244546 | 3.85 *<4.5* | 16 |
| settings.notify | 19:00 Coffs, yarım saat sonra. | other | #96a9a8 | #03272b / #14383c | 5.14 | 19 |
| settings.notify | Şimdi: Dişçiyi ara. | other | #92a5a3 | #04262b / #082b2f | 5.82 | 19 |
| settings.notify | Bildirimler | fg | #eef6f1 | #0b2d34 / #34666f | 5.83 | 37 |
| settings.notify | Tamam | fg | #f9f3e5 | #0b2226 / #326063 | 6.35 | 44 |
| settings.notify | 15 dk | fg2 | #cfe2de | #0c2227 / #1e454f | 7.72 | 32 |
| settings.notify | 1 saat | fg2 | #cfe2de | #0c2226 / #1e454f | 7.72 | 32 |
| settings.notify | Geri | fg2 | #cfe2de | #081e24 / #18444a | 7.93 | 44 |
| settings.notify | 30 dk | fg | #f8f2e4 | #0c2226 / #1e454f | 9.32 | 32 |
| settings.notify | Saatli şeyleri hatırlat | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.notify | Ne kadar önce | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.notify | Saati olan şeylerde ve teslimi yaklaşanlarda,… | fg2 | #cfe2de | #061e25 / #142e34 | 10.60 | 35 |
| stage | yarın annemi ara | fg3 | #a0bcbc | #062026 / #24494e | 4.87 | 36 |
| stage | shift | fg | #ffffff | #1d2224 / #434646 | 9.53 | 54 |

### In the tree, not drawn

Best ratio under 1.3: nothing of the text shows on the ground (opacity 0, a closed stack's hidden copy,
a layer under another). Left out of the tables above; VoiceOver still finds them.

home:  · Dönem projesi · bugün 3 saat, home: 1 saat, home: 3 saat, home: Okul

