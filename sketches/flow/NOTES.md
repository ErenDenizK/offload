# First-run flow and empty home: state for the next agent

Pages:
- `whiteboard.html`: the black-and-white onboarding whiteboard, **round 2** (answers T86, §63). Waits for his verdict.
- `index.html` (artifact https://claude.ai/artifact/FcptxxQQM7hCAKyn7S57J9): round 1, themed and animated, never reviewed. Reference for ideas only; its structure is not approved.

## Round 2 state
Same board mechanics (pannable canvas, bot track along the top, arrows with triggers, Duygu / Bot / Sapma under each step, Turkish notes panel, "Genel bakış").

1 Uyku (bot asleep, nothing else) · 2 Uyanış ("Merhaba.") · 3 Gösteri (four wordless beats: söylenir, alır, taşır, koyar/düzenler; a tap skips) · 4 Ad ("Bana bir isim ver." on a line to write on) · 5 Dünya (full-screen editor, the only A/B) · 6 Mikrofon (bot asks "… izin verir misin?", then iOS; refusal branch "Atla" / "Tekrar dene") · 7 İlk şey · 8 Anahtar, at the moment of need (+ "Sonra" branch) · 9 Teslim · 10 Geri dönüş, boş.

## What changed and why
- One line per moment; no headline + subtitle pairs. A second text sits lower under a hairline, small (T86#2, §63).
- Hairlines carry structure: a writing line for the name, two choices split by a vertical rule (T86#7).
- The skit replaces "Merhaba + explanation" and comes before the name, so he knows what the creature does before he names it (T86#4). Alternative noted once: name and world first, skit after, in his world (the research order).
- World picker is §63 exactly: real home slightly zoomed out, lit bevelled edges, neighbour worlds at the sides, no sheet/panel/card. A = dots pill opens into a horizontal slider; **B = vertical slider above the bot, pill beside it (recommended)**: the horizontal swipe stays for the world, fullness goes vertical, the two gestures never compete. Settings opens the same view.
- Claude key moved from mid-tour to right after the first utterance, while that sentence is held raw at the top: the need is visible and "Sonra" loses nothing. One bot line, one field (underline, Yapıştır), "Bu telefonda kalır. | Anahtar nedir" on a rule, "Sonra". No Kaydet: pasting tries the key.
- Name: user's name is not asked; no B. Research suggested a pre-filled name; he asked for a blank, he wins (noted on the board). Research also kept the key out of the tour; he enters his own key, so it stays in, at need.
- Empty-home placeholder variant dropped. Steps 7 and 9 kept but lighter; he judges them later.
- Bot: one size, two front-facing eyes (closed lines when asleep), no tilt, no hands.

## Gaps noticed (not patched here)
- Settings needs a user-visible key row (Bot page) for someone who taps "Sonra" in 8.
- The empty-name case ("adsız kalır") needs a place in Settings › Bot to name it later.

## Open question for Eren
Bot uyurken: senin dokunuşunla mı uyansın, yoksa birkaç saniye sonra kendiliğinden mi?

## Shots
`node sketches/flow/shoot_whiteboard.js` writes `shots_whiteboard/` (390×844 and 1440×900, plus the full board) and reports console errors (none on 2026-12-01, round 2).


Whiteboard artifact: https://claude.ai/artifact/DhSB9WXCjKKtNc69t8SLsK (holds round 1; round 2 is not republished there yet).
