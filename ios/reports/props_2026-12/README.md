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
