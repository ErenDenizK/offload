# Empty home: skeleton study (T88 #7, T89, DL §59, §66)

`index.html` is a greybox board: the home's alignment system first, then five clock-page layouts, then the
best two under stress (other times, the longest day line, 11:11) and handing over to the normal home with
one thing in it. Guides on by default ("Çizgiler" toggles them); a tap on a phone opens it 1:1; "Notlar" is
the Turkish notes view with the question for Eren.

Feeling it serves: relief. A clear day, nothing waiting; the page is the world's, the time is the one fact.

## The system (real numbers)

390 × 844 (iPhone 16e/15), safe insets 47 / 34. Gutter 16 (`space.gutter`). Header line
y = 47 + 0.35 × 763 = 314.05 (`layout.headerTopShare` × safe height, as `Header.swift`). Date 13.5/17.55 w620,
then 10, sentence 31/35.34 w700, then 8, sub 16/22.4 (`type.roles`, `layout.gaps`). Bot 56 at x 318, y 730
(24 above the safe bottom, 16 from the right, as `BotView.rightGap/bottomGap`): band 730–786, centre 758 / 346.
In the band text stops at 302 (bot − gutter).

All type is placed by its ink: the visible left edge sits on the guide (canvas metrics), and the clock hangs
from or stands on lines by its digit height. Box alignment leaves digits 4–5 px inside at 93 pt and
14–20 px inside at 240 pt; the native header aligns boxes today (1–2 px at 31 pt, fine there).

## Layouts

| | Axis | Hand-over to the normal home |
|---|---|---|
| A Bant | digit height = bot height: digits 730–786, line 16 above, left edge 16 | bot stays; clock and line just go |
| **B Başlığın yerinde** (pick) | line at the date's slot, clock at the sentence's digit line, exactly 3× the sentence (93) | line drops its tail and is the date; clock scales 1/3 into the sentence |
| C Tam ölçü | light clock fitted 16→374, hung from the header line, line 24 under | clock dissolves; line moves up to the date |
| D Ufuk çizgisi | a hairline on the bot's centre line (16→302); clock stands on it, line hangs under with its baseline on the bot's base, equal gaps | rule draws into the bot; the rest goes |
| E Sütun | line at the date's slot; hours hang from the sentence's digit line, minutes stand on the band top (730); size solved to fill exactly | as B |

Pick B: no new axis, the empty page is the normal home minus things, striking by scale contrast
(13.5 / 93 / empty field). E is the bolder alternative with the same hand-over.

## Measured (Playwright, `node sketches/empty/shoot.js` then `python3 sketches/empty/measure.py`)

- 5 layouts × 5 times (16:40, 09:05, 23:59 with the longest line, 11:11, 20:08) + 2 hand-over frames:
  59 text elements, each screenshotted alone at 2x and measured by pixel.
- Left ink vs guide: max **1.0 px** (E 23:59 hours; thin stroke antialiasing). C right ink vs 374: max 0.5 px.
- Vertical ink vs the metric prediction at the claimed line: max 2.0 px (D 09:05, round digits).
- No text in the bot's band crosses 302. Longest line ("Cumartesi, 29 Ağustos · Bugün açık.") ends at 270.
- Zero console errors at 390×844 and 1440×900; no horizontal page scroll at either.
- C only works if its size follows the digits: 142 pt (20:08) to 220 pt (11:11). At a fixed size its right
  edge falls 31 px short at 16:40 and 130 px at 11:11. Not calm; recorded as its failure.

## Not verified

- Rendered with Inter here; on his phone the stack resolves to SF Pro Rounded (metrics are read at run time,
  so the ink alignment follows, but the frames in `shots/` are Inter).
- The normal home's zero-load gaps under the sentence (label, first row) are approximate; the header is exact.
- Motion of the hand-over is described, not drawn (skeleton study, no animation).


## Verdict (T90): A or B, probably B; E not chosen. Both go into the app behind a developer switch so he can judge on the phone. Artifact: https://claude.ai/artifact/BT16ySpbUhEfNFkPKncVjM
