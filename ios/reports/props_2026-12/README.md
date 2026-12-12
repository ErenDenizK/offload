# §95 props in ordinary waits — sim strips, 11 Dec 2026

Own sim, Debug, canned answer with `-cannedDelay` 2.2 / 4 / 8 s, `-thinkingClock` (the wait's own time, drawn above the
bot once it leaves the crop). Each strip: the bot's corner every 100 ms from the end of his speech.

| wait | what he sees |
|---|---|
| 2.2 s (`wait_2_2.jpg`) | cloud from +0.9, readable at +1.0; laptop arriving +2.1–2.5 (lid not yet open); answer |
| 4 s (`wait_4.jpg`) | cloud, then the laptop lands and opens, screen lit; answer |
| 8 s (`wait_8.jpg`) | cloud +0.9; laptop from +2.1, open by +2.9; cup from +6.3, landed +6.5 with steam; answer +8.18 |

On the wait clock (≈ video − 0.16 s): cloud ≈ 0.7, laptop lands ≈ 1.9, cup ≈ 6.15.

Why he never saw a prop on the phone: the phone build is Debug and the flag is on (no `debug.thinkingProps` key, default
true), Reduce Motion is off. His real request times (phone request log, to 6 Dec) are mostly 1.2–4.4 s, median ≈ 2.3 s;
the laptop came at 5.5 s, so almost no wait reached it. Timing, not the build.

Open: on the answer the lid shuts and the laptop drops (≈ 170 ms), but the bot leaves for the line at ≈ 250 ms and what
is still out (the cup, the last of the laptop) goes with that cut instead of finishing its stow.

## Second pass (lead, same day)

Laptop leaves at 1.2 s and opens as it lands; the cloud stays until it is down; the cup about 40 % of the bot's width
with readable steam; faster stow (spring 0.22 s). Re-shot `wait_2_2.jpg` and `wait_8.jpg`:

- 2.2 s: cloud from +0.9; laptop lands +1.6–1.8, lid opening +1.9, screen lit from ≈ +2.0 (wait clock ≈ 1.85) with the
  cloud still above until ≈ +2.2; answer at clock 2.29; laptop shut and shrinking at 2.46, gone by 2.53.
- 8 s: cup lands at clock ≈ 6.2, steam visible; answer at 8.05; laptop gone and cup shrinking under the bot at 8.22,
  all away by 8.29 (≈ 240 ms), so the bot's leave no longer cuts a full prop. The bot's travel was not held (holding
  it would delay the line by about 0.35 s, over the 150 ms limit).
- `wait_4.jpg` is from the first pass.

## Round 7 B and §97 idle props (12 Dec)

- `b_wait8.jpg`, `b_wait22.jpg`: placement B on the stage, 8 s and 2.2 s canned waits (the bot's corner every 100 ms
  from the end of speech). Cloud, laptop out ≈ 1.8 s after speech, cup at clock ≈ 6; everything away ≈ 260 ms after the
  answer.
- `idle_laptop_beside_6gun.jpg`, `idle_cup_beside_6gun.jpg`: the idle prop on the home beside the "6 gün" row
  (sample data). Neither touches text.
- Never on text: home text (row titles, details, notes, hours, leaves, group names, counts and pieces, section labels)
  reports its frame; before a prop comes out, its landed box (lid fully open; the cup with handle and steam) plus 4 pt
  must touch none of it. The chosen prop, else the other one; with no room for either the moment is skipped and the
  90 s gap starts. Checked on the sim: with the "23:59" of "Sonuç bölümünü yaz" scrolled beside the bot, every moment
  logged `idle-prop-skip`.
