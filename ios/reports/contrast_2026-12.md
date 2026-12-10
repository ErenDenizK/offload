# Contrast: what the table says (2026-12-10)

Part 1 of `docs/handoff/access_type_contrast_2026-12-10.md`. Measured only; no colour changed. Screens: the home,
the overview, Settings (root, Bot, Bildirimler), the stage with typed words, in stone and in water (the light
sample day, still light). Half-size screenshots: `contrast_2026-12/`. Re-run: `ContrastStudyUITests` with
`TEST_RUNNER_CONTRAST_OUT=<folder>`, then `ios/scripts/contrast_table.py <folder>`.

## Read against the rule (4.5 under 18 pt, 3 at 18 pt or above, 3 for text that repeats a shape)

- **fg** passes everywhere: worst 7.5 (stone), 5.6 (water).
- **fg2** passes everywhere: worst 5.3 (stone), 4.7 (water).
- **fg3** is the edge: worst 3.9 (stone), 4.1 (water); under 4.5 at 16 pt on
  - the home's date line "Cumartesi, 28 Kasım" (stone, 3.9: it sits on the light patch of the texture),
  - the overview's hours "17:00", "23:59" (4.1 to 4.5 on the strip cards),
  - the stage's typed words (4.0 to 4.5, but at about 30 pt, so 3 to 1 applies and they pass).
- **fg4** fails 4.5 wherever it carries words: 3.0 to 4.6:
  - the work row's dim form on the home ("Dönem projesi", "6 gün": 4.0 to 4.2),
  - the day bar's days beyond this week ("Cum", "Cmt", "Paz": 3.9; they repeat a place, 3 to 1 may apply),
  - Bildirimler' example reminders while reminders are off ("Şimdi: Dişçiyi ara." 3.4, "19:00 Coffs, yarım saat
    sonra." 3.0).
- **Other tones** (mixed or dimmed by opacity), under 3:
  - Bildirimler' example reminders while off: the hours "18:30", "10:59" (2.0 to 2.2) and their "Kapat", "Sonra"
    (2.7). The whole block is drawn dim because the switch is off; it reads as off, but the words are hard to read.
  - the bottom fade over the home's last row ("Literatür özeti" 1.6): the fade is the design (the list runs under
    the bot's band); not text to be read there.
  - "1 sa boş" (2.1) on the home: a faint copy of the day line's open form; the closed line does not show it.
  - water: the area word "Okul" on a strip card (4.15, area colour on its card).
- **Not drawn but in the tree** (best ratio under 1.3, listed per world at the end): "+0", "·", "1 saat", the
  stack counter under the bot, the closed stack's back copies. Not contrast issues; VoiceOver still finds them,
  a separate question.

How it was measured, and its limits: text colour is the glyph cores inside each element's frame, ground a ring 1
to 3 pt around it with neighbouring glyphs taken out; frames are XCUI's, so a frame that holds two tones (a row
button) is read as its strongest one. Line height in pt stands in for size. Small text (9 pt calendar letters)
has few glyph pixels and reads a little low.

# Contrast as drawn, per world (2026-12-10)

Measured from simulator screenshots (iPhone 17 Pro simulator, still light, the light sample day, Turkish) by
`ios/scripts/contrast_table.py` from `ContrastStudyUITests`. No colour was changed. Text colour: the glyph cores
inside each text's frame; ground: a ring 1 to 3 pt outside it, darkest and lightest (5th and 95th percentile).
Ratios are WCAG 2 contrast ratios; "worst" is the text against its lightest-near ground for light text.
Line height in pt stands in for the size (the roles' sizes are in Tokens.Text). Tone: the nearest of the
world's fg, fg2, fg3, fg4 as drawn (within 24 RGB units), else "other" (area words, accents, mixed tones).

## stone

Tones as drawn: fg #f7eee4, fg2 #ddd0d4, fg3 #ad9fae, fg4 #857889, surface #2e2531, ink #1b151d

### By tone

| Tone | Text as drawn | Darkest ground | Lightest ground | Worst ratio | Best ratio | Line heights (pt) | Under 4.5 | Under 3 | Count |
|---|---|---|---|---|---|---|---|---|---|
| fg | #f7eee4 | #17101a | #554949 | 7.52 | 16.26 | 16, 19, 30, 32, 37, 44, 48, 74 | 0 | 0 | 39 |
| fg2 | #ddd0d4 | #1d0f1f | #5a4e4d | 5.34 | 12.32 | 14, 15, 16, 19, 32, 35, 38, 44, 48 | 0 | 0 | 31 |
| fg3 | #ad9fae | #201623 | #563c50 | 3.87 | 7.29 | 14, 16, 22, 36, 44, 48 | 5 | 0 | 14 |
| fg4 | #857889 | #1a121c | #3d323c | 3.09 | 4.61 | 16, 19, 38 | 6 | 0 | 6 |
| other | mixed | #140f17 | #f7eee4 | 1.01 | 16.12 | 9, 10, 14, 15, 16, 17, 19, 20, 38, 54 | 11 | 11 | 29 |

### Every text

| Screen | Text | Tone | Drawn | Ground dark / light | Worst | Line h |
|---|---|---|---|---|---|---|
| home | 1 saat | other | #1d1420 | #1f1521 / #3a303a | 1.01 **<3** | 16 |
| home | 4 | other | #1f1620 | #211721 / #cbc4b9 | 1.01 **<3** | 16 |
| home | · | other | #2c1f2c | #2e202e / #f7eee4 | 1.02 **<3** | 16 |
| home | +0 | other | #2c1f2c | #2f212f / #f7eee4 | 1.03 **<3** | 16 |
| home | 4 | other | #edbaa2 | #3b2431 / #e1a88d | 1.19 **<3** | 17 |
| home | Literatür özeti | other | #423d40 | #140f17 / #211a24 | 1.59 **<3** | 19 |
| home | 1 sa boş | other | #615466 | #231825 / #2c242e | 2.12 **<3** | 15 |
| home | Cumartesi, 28 Kasım | fg3 | #ad9fae | #39263b / #563c50 | 3.87 *<4.5* | 16 |
| home | Cmt | fg4 | #857889 | #251d28 / #251d28 | 3.93 *<4.5* | 38 |
| home | Paz | fg4 | #857889 | #251d28 / #251d28 | 3.93 *<4.5* | 38 |
| home | Dönem projesi | fg4 | #877c82 | #1b131d / #221b23 | 4.19 *<4.5* | 16 |
| home | 6 gün | fg4 | #877d82 | #1a121c / #221b24 | 4.23 *<4.5* | 16 |
| home | CUM | other | #b9a9cb | #211722 / #473c4c | 4.76 | 9 |
| home | Okul | other | #d3bded | #504358 / #52455a | 5.21 | 16 |
| home | 5 gün | fg2 | #ddd0d4 | #584b4b / #5a4e4d | 5.34 | 16 |
| home | BUGÜN | other | #958895 | #150f17 / #1a131a | 5.41 | 14 |
| home | 23:59 | fg2 | #ddd0d4 | #524559 / #54475b | 5.78 | 16 |
| home | Resmi işler | other | #f1d9a4 | #564a49 / #584c4b | 5.96 | 16 |
| home | TESLİMLER | fg3 | #ad9fae | #201623 / #302230 | 5.97 | 44 |
| home | TESLİMLER | fg3 | #ad9fae | #221724 / #2b1e2c | 6.30 | 14 |
| home | · | fg3 | #ad9fae | #241926 / #291d2b | 6.40 | 16 |
| home | Cum | other | #c8acef | #251d28 / #362e37 | 6.62 | 38 |
| home | CUM | other | #3b2431 | #e1a68a / #f9d3bd | 6.76 | 9 |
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
| home | 3 | other | #1b151d | #cfc0b2 / #f5ece1 | 10.10 | 17 |
| home | Fizik lab raporu bu gece teslim. | fg | #f7eee4 | #231727 / #463045 | 10.35 | 74 |
| home | 3 | fg2 | #ddd0d4 | #251926 / #2a1e2b | 10.65 | 14 |
| home | PER | other | #2d2030 | #f0d490 / #f5ece1 | 10.67 | 9 |
| home | Coffs | fg2 | #ddd0d4 | #1b121f / #1f1522 | 11.82 | 16 |
| home | 14:20 | fg | #f7eee4 | #2b1e2c / #372836 | 12.05 | 16 |
| home | 17:00 | fg | #f7eee4 | #2a1d2b / #342533 | 12.55 | 16 |
| home | 19:00 | fg | #f7eee4 | #1d1321 / #271b29 | 14.36 | 16 |
| overview | 23:59 | fg3 | #ad9fae | #42373c / #463b3f | 4.26 *<4.5* | 16 |
| overview | 23:59 | fg3 | #ad9fae | #3e3345 / #423748 | 4.46 *<4.5* | 16 |
| overview | 17:00 | fg3 | #ad9fae | #3e3345 / #423748 | 4.46 *<4.5* | 16 |
| overview | Teslimler | fg3 | #ad9fae | #302735 / #312836 | 5.61 | 16 |
| overview | bugün | fg3 | #ad9fae | #2a2130 / #2c2331 | 6.00 | 16 |
| overview | 5 gün | fg3 | #ad9fae | #2a2130 / #2a2130 | 6.14 | 16 |
| overview | 6 gün | fg3 | #ad9fae | #2a2130 / #2a2130 | 6.14 | 16 |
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
| settings | Buraya bana basılı tutarak da gelebilirsin. | fg2 | #ddd0d4 | #2b212e / #564b58 | 5.52 | 16 |
| settings | Bot | fg3 | #b1a4ae | #1d1822 / #29212b | 6.53 | 48 |
| settings | Taş · Erik ve kayısı | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Yok | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Türkçe | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Bu telefonda | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Kapalı | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | 1.0 | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | speech | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings | Tamam | fg | #faf3e9 | #281925 / #5b3d4d | 8.59 | 44 |
| settings | Ortam | fg2 | #ddd0d4 | #1f1923 / #2c242d | 10.05 | 48 |
| settings | Ses ve dil | fg | #f7eee4 | #392e3e / #3d3141 | 10.68 | 19 |
| settings | Ortam | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Bot | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Verin | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Bildirimler | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Hakkında | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Geliştirici | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings | Verin | fg2 | #ddd0d4 | #1c1720 / #261e28 | 10.82 | 48 |
| settings | Ayarlar | fg | #f7eee4 | #2c192b / #372034 | 12.90 | 37 |
| settings | Ses ve dil | fg | #f7eee4 | #1c1720 / #271f29 | 13.93 | 48 |
| settings | Bildirimler | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings | Hakkında | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings.bot | Adsız | fg3 | #ad9fae | #392e3e / #3d3241 | 4.82 | 22 |
| settings.bot | Ad vermek zorunda değilsin. Verirsen kendi ad… | fg2 | #ddd0d4 | #251926 / #4b3f48 | 6.68 | 35 |
| settings.bot | Az | fg2 | #ddd0d4 | #241c29 / #3e3342 | 8.00 | 32 |
| settings.bot | Yok | fg2 | #ddd0d4 | #392e3e / #3c3141 | 8.23 | 16 |
| settings.bot | Tamam | fg | #faf3e9 | #281925 / #5b3d4d | 8.59 | 44 |
| settings.bot | Geri | fg2 | #ddd0d4 | #1d0f1f / #351c31 | 10.32 | 44 |
| settings.bot | Claude anahtarı | fg | #f7eee4 | #392e3e / #3d3141 | 10.68 | 19 |
| settings.bot | Adı | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.bot | Ne kadar konuşsun | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.bot | Olağan | fg | #faf3e9 | #201724 / #3e3342 | 10.85 | 32 |
| settings.bot | Bot | fg | #f7eee4 | #2c182b / #362135 | 12.84 | 37 |
| settings.bot | Claude anahtarı | fg | #f7eee4 | #1c1720 / #261e28 | 14.09 | 48 |
| settings.notify | 18:30 | other | #6a5e6a | #372c38 / #3c313c | 2.02 **<3** | 16 |
| settings.notify | 10:59 | other | #625662 | #2b212b / #322732 | 2.06 **<3** | 16 |
| settings.notify | Kapat | other | #796f76 | #2d2530 / #382f39 | 2.66 **<3** | 16 |
| settings.notify | Sonra | other | #786e75 | #2a222d / #362d37 | 2.70 **<3** | 16 |
| settings.notify | 19:00 Coffs, yarım saat sonra. | fg4 | #877e7f | #241b26 / #3d323c | 3.09 *<4.5* | 19 |
| settings.notify | Şimdi: Dişçiyi ara. | fg4 | #7e7476 | #251c26 / #2c222d | 3.38 *<4.5* | 19 |
| settings.notify | Saati olan şeylerde ve teslimi yaklaşanlarda,… | fg2 | #ddd0d4 | #2c1c2d / #473241 | 7.80 | 35 |
| settings.notify | 15 dk | fg2 | #ddd0d4 | #201926 / #3e3342 | 8.00 | 32 |
| settings.notify | 1 saat | fg2 | #ddd0d4 | #211825 / #3e3342 | 8.00 | 32 |
| settings.notify | Tamam | fg | #faf3e9 | #281925 / #5b3d4d | 8.59 | 44 |
| settings.notify | Geri | fg2 | #ddd0d4 | #1d0f1f / #351c31 | 10.32 | 44 |
| settings.notify | Saatli şeyleri hatırlat | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.notify | Ne kadar önce | fg | #f7eee4 | #392e3e / #3c3141 | 10.72 | 19 |
| settings.notify | 30 dk | fg | #f9f3e9 | #211825 / #3e3342 | 10.83 | 32 |
| settings.notify | Bildirimler | fg | #f7eee4 | #2d182b / #362134 | 12.85 | 37 |
| stage | yarın annemi ara | fg3 | #ad9fae | #2a1a29 / #523b4a | 4.01 *<4.5* | 36 |
| stage | shift | other | #ffffff | #232023 / #464546 | 9.54 | 54 |

### In the tree, not drawn

Best ratio under 1.3: nothing of the text shows on the ground (opacity 0, a closed stack's hidden copy,
a layer under another). Left out of the tables above; VoiceOver still finds them.

home:  · Dönem projesi · bugün 3 saat, home: 3 saat, home: Okul

## water

Tones as drawn: fg #eef6f1, fg2 #c7dad6, fg3 #99b4b4, fg4 #6f898a, surface #003a3e, ink #0f1a1e

### By tone

| Tone | Text as drawn | Darkest ground | Lightest ground | Worst ratio | Best ratio | Line heights (pt) | Under 4.5 | Under 3 | Count |
|---|---|---|---|---|---|---|---|---|---|
| fg | #eef6f1 | #000d12 | #37696e | 5.60 | 17.90 | 16, 19, 30, 32, 37, 44, 48, 54, 74 | 0 | 0 | 40 |
| fg2 | #c7dad6 | #001217 | #416153 | 4.72 | 13.13 | 14, 15, 16, 19, 32, 35, 38, 44, 48 | 0 | 0 | 31 |
| fg3 | #99b4b4 | #011218 | #284f48 | 4.14 | 8.67 | 14, 16, 22, 36, 44, 48 | 4 | 0 | 14 |
| fg4 | #6f898a | #00191d | #1c3d42 | 3.00 | 4.53 | 16, 19, 38 | 6 | 0 | 6 |
| other | mixed | #00080c | #f4ecd9 | 1.01 | 14.81 | 9, 10, 14, 15, 16, 17, 19, 20, 38 | 12 | 10 | 27 |

### Every text

| Screen | Text | Tone | Drawn | Ground dark / light | Worst | Line h |
|---|---|---|---|---|---|---|
| home | 4 | other | #000d12 | #000e14 / #cac2ae | 1.01 **<3** | 16 |
| home | +0 | other | #1a383f | #05191f / #112f38 | 1.13 **<3** | 16 |
| home | 4 | other | #e9cdb7 | #1c2c30 / #debea8 | 1.15 **<3** | 17 |
| home | · | other | #1d3e45 | #04181f / #14333b | 1.17 **<3** | 16 |
| home | Literatür özeti | other | #3c494c | #040d12 / #14282f | 1.64 **<3** | 19 |
| home | 1 sa boş | other | #4a6171 | #02141a / #083539 | 2.05 **<3** | 15 |
| home | Cmt | fg4 | #6f898a | #002e32 / #002e32 | 3.91 *<4.5* | 38 |
| home | Paz | fg4 | #6f898a | #002e32 / #002e32 | 3.91 *<4.5* | 38 |
| home | CUM | other | #bb9cca | #000e14 / #334856 | 3.96 *<4.5* | 9 |
| home | Dönem projesi | fg4 | #738281 | #00191d / #05262a | 3.98 *<4.5* | 16 |
| home | 6 gün | fg4 | #738382 | #021c20 / #08262a | 4.01 *<4.5* | 16 |
| home | Okul | other | #d5acf0 | #395263 / #3c5465 | 4.15 *<4.5* | 16 |
| home | 5 gün | fg2 | #c7dad6 | #3f5f50 / #416153 | 4.72 | 16 |
| home | Cum | other | #cc93ee | #002e32 / #133e42 | 5.00 | 38 |
| home | Resmi işler | other | #efe185 | #3d5d4f / #3f6051 | 5.25 | 16 |
| home | 23:59 | fg2 | #c7dad6 | #3b5364 / #3d5666 | 5.30 | 16 |
| home | BUGÜN | other | #80999a | #00080c / #0c1b1f | 5.82 | 14 |
| home | Cumartesi, 28 Kasım | fg3 | #99b4b4 | #06262e / #12363d | 5.89 | 16 |
| home | TESLİMLER | fg3 | #99b4b4 | #011218 / #073438 | 6.13 | 44 |
| home | Kira | fg | #eef6f1 | #385548 / #3d5d4e | 6.64 | 19 |
| home | TESLİMLER | fg3 | #99b4b4 | #03151b / #122b30 | 6.75 | 14 |
| home | CMT | other | #02242a | #ce98ee / #f3ead5 | 7.26 | 9 |
| home | Fizik lab raporu | fg | #eef6f1 | #364d5d / #395263 | 7.45 | 19 |
| home | 22:00 | fg | #eef6f1 | #000d12 / #395163 | 7.54 | 16 |
| home | sonrası boş | fg | #eef6f1 | #364f61 / #395163 | 7.54 | 16 |
| home | 28 | other | #0f1a1e | #cc94ee / #f3ead5 | 7.62 | 17 |
| home | Bgn | fg2 | #c7dad6 | #002e32 / #133e42 | 8.04 | 38 |
| home | Paz | fg2 | #c7dad6 | #002e32 / #133e42 | 8.04 | 38 |
| home | Pzt | fg2 | #c7dad6 | #002e32 / #133e42 | 8.04 | 38 |
| home | Sal | fg2 | #c7dad6 | #002e32 / #133e42 | 8.04 | 38 |
| home | Çar | fg2 | #c7dad6 | #002e32 / #133e42 | 8.04 | 38 |
| home | CUM | other | #1c2c30 | #ddbca6 / #f6e2cf | 8.14 | 9 |
| home | Per | other | #efd956 | #002e32 / #133e42 | 8.20 | 38 |
| home | · | fg3 | #99b4b4 | #011218 / #03171d | 8.34 | 16 |
| home | 3 | other | #0f1a1e | #c7c0a5 / #f3ead4 | 9.70 | 17 |
| home | 17:00 Grup toplantısı ve 19:00 Coffs. | fg2 | #c7dad6 | #01161c / #0f2e35 | 9.87 | 19 |
| home | 14:20 | fg | #eef6f1 | #03161c / #1f4249 | 9.87 | 16 |
| home | 3 | fg2 | #c7dad6 | #011319 / #112b31 | 10.21 | 14 |
| home | Şimdi | fg2 | #c7dad6 | #001319 / #16292e | 10.37 | 16 |
| home | PER | other | #02242a | #f0da5b / #f3ead6 | 11.55 | 9 |
| home | Coffs | fg2 | #c7dad6 | #001218 / #091f25 | 11.69 | 16 |
| home | 2 sa boş | fg2 | #c7dad6 | #001217 / #091d23 | 11.91 | 15 |
| home | Grup toplantısı | fg2 | #c7dad6 | #001218 / #071d23 | 11.93 | 16 |
| home | Fizik lab raporu bu gece teslim. | fg | #eef6f1 | #01181f / #15343a | 12.05 | 74 |
| home | 17:00 | fg | #eef6f1 | #02141a / #0f2a32 | 13.66 | 16 |
| home | 19:00 | fg | #eef6f1 | #011319 / #0d2830 | 14.00 | 16 |
| overview | 23:59 | fg3 | #99b4b4 | #244c45 / #284f48 | 4.14 *<4.5* | 16 |
| overview | 23:59 | fg3 | #99b4b4 | #234551 / #274854 | 4.46 *<4.5* | 16 |
| overview | 17:00 | fg3 | #99b4b4 | #234551 / #274854 | 4.46 *<4.5* | 16 |
| overview | Teslimler | fg3 | #99b4b4 | #06383b / #083a3c | 5.68 | 16 |
| overview | bugün | fg3 | #99b4b4 | #003336 / #023538 | 6.08 | 16 |
| overview | 5 gün | fg3 | #99b4b4 | #003336 / #003336 | 6.25 | 16 |
| overview | 6 gün | fg3 | #99b4b4 | #003336 / #003336 | 6.25 | 16 |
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
| settings | Buraya bana basılı tutarak da gelebilirsin. | fg2 | #c7dad6 | #152b33 / #445548 | 5.47 | 16 |
| settings | Bot | fg3 | #99b4b4 | #012226 / #043236 | 6.30 | 48 |
| settings | Tamam | fg | #f9f3e5 | #0e2225 / #2c5e65 | 6.55 | 44 |
| settings | Su · Lagün | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | Yok | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | Türkçe | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | Bu telefonda | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | Kapalı | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | 1.0 | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | speech | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings | Ayarlar | fg | #eef6f1 | #0b2e36 / #235059 | 8.08 | 37 |
| settings | Ortam | fg2 | #c7dad6 | #032328 / #073539 | 9.15 | 48 |
| settings | Ortam | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Bot | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Ses ve dil | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Verin | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Bildirimler | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Hakkında | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Geliştirici | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings | Verin | fg2 | #c7dad6 | #002025 / #002f33 | 9.92 | 48 |
| settings | Ses ve dil | fg | #eef6f1 | #002025 / #013034 | 12.95 | 48 |
| settings | Bildirimler | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings | Hakkında | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings.bot | Adsız | fg3 | #99b4b4 | #19414b / #1d454e | 4.74 | 22 |
| settings.bot | Tamam | fg | #f9f3e5 | #0e2225 / #2c5e65 | 6.55 | 44 |
| settings.bot | Az | fg2 | #c7dad6 | #0e252d / #1e454f | 7.14 | 32 |
| settings.bot | Yok | fg2 | #c7dad6 | #19414b / #1c444e | 7.26 | 16 |
| settings.bot | Geri | fg2 | #c7dad6 | #091f23 / #1c4449 | 7.31 | 44 |
| settings.bot | Ad vermek zorunda değilsin. Verirsen kendi ad… | fg2 | #c7dad6 | #061c21 / #2a3f44 | 7.62 | 35 |
| settings.bot | Bot | fg | #eef6f1 | #0b2d35 / #1f4b53 | 8.72 | 37 |
| settings.bot | Olağan | fg | #f9f3e4 | #0c2025 / #1e454f | 9.39 | 32 |
| settings.bot | Adı | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Ne kadar konuşsun | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Claude anahtarı | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.bot | Claude anahtarı | fg | #eef6f1 | #002025 / #002f33 | 13.12 | 48 |
| settings.notify | 18:30 | other | #4d6b6e | #18373c / #1d3d41 | 2.03 **<3** | 16 |
| settings.notify | 10:59 | other | #466467 | #08262a / #102f35 | 2.22 **<3** | 16 |
| settings.notify | Kapat | other | #60797a | #113033 / #1c393c | 2.66 **<3** | 16 |
| settings.notify | Sonra | other | #5e7878 | #0f2e32 / #19373a | 2.69 **<3** | 16 |
| settings.notify | 19:00 Coffs, yarım saat sonra. | fg4 | #708586 | #042228 / #1c3d42 | 3.00 *<4.5* | 19 |
| settings.notify | Şimdi: Dişçiyi ara. | fg4 | #667a7b | #052126 / #0b282d | 3.42 *<4.5* | 19 |
| settings.notify | Bildirimler | fg | #eef6f1 | #0c2e36 / #37696e | 5.60 | 37 |
| settings.notify | Tamam | fg | #f9f3e5 | #0e2225 / #2c5e65 | 6.55 | 44 |
| settings.notify | 15 dk | fg2 | #c7dad6 | #0c2227 / #1e454f | 7.14 | 32 |
| settings.notify | 1 saat | fg2 | #c7dad6 | #0c2226 / #1e454f | 7.14 | 32 |
| settings.notify | Geri | fg2 | #c7dad6 | #091f23 / #1c4449 | 7.31 | 44 |
| settings.notify | 30 dk | fg | #f8f2e4 | #0c2226 / #1e454f | 9.32 | 32 |
| settings.notify | Saatli şeyleri hatırlat | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.notify | Ne kadar önce | fg | #eef6f1 | #19414b / #1d444e | 9.60 | 19 |
| settings.notify | Saati olan şeylerde ve teslimi yaklaşanlarda,… | fg2 | #c7dad6 | #071e25 / #102e35 | 9.85 | 35 |
| stage | yarın annemi ara | fg3 | #99b4b4 | #062026 / #24494e | 4.46 *<4.5* | 36 |
| stage | shift | fg | #ffffff | #1e2123 / #434646 | 9.53 | 54 |

### In the tree, not drawn

Best ratio under 1.3: nothing of the text shows on the ground (opacity 0, a closed stack's hidden copy,
a layer under another). Left out of the tables above; VoiceOver still finds them.

home:  · Dönem projesi · bugün 3 saat, home: 1 saat, home: 3 saat, home: Okul

