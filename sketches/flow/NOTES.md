# First-run flow and empty home: state for the next agent

Pages:
- `whiteboard.html`: the black-and-white onboarding whiteboard he asked for (T85#8, §62). Current. Not yet reviewed by him.
- `index.html` (artifact https://claude.ai/artifact/FcptxxQQM7hCAKyn7S57J9): round 1, themed and animated, never reviewed. Reference for ideas only; its structure is not approved.

## What the whiteboard holds
One pannable canvas (drag, scroll, pinch; "Genel bakış" fits the whole tour). Nine steps joined by arrows labelled with their trigger; under each frame: Duygu · Bot · Sapma. A track along the top shows the bot's place in each frame (orta → evdeki yeri → üst → evdeki yeri). Greys and type match `sketches/settings/skeleton.html`. Turkish notes panel with one question.

1 Doğuş · 2 İlk söz · 3 Dünya (A home full screen = shared world picker, recommended; B home in a card) · 4 Ad (A name the bot, recommended; B his name) · 5 Mikrofon (+ refusal branch) · 6 Claude anahtarı (+ "Sonra" branch) · 7 İlk şey, yaparak (a waits at its place, b listens) · 8 Teslim (the thing lands, near-empty home) · 9 Geri dönüş, boş (A calm page, recommended; B placeholders).

Rules kept: the bot is one size in every frame, never tilts toward the viewer, no hands; no red, no praise, no exclamation marks.

## Gaps noticed (not patched here)
- The settings skeleton has the API key only under Geliştirici. Someone who taps "Sonra" in step 6 needs a key row in a user-visible place (Bot page).
- In the world picker A the bottom panel covers the bot's real rest place, so the bot sits just above the panel.

## Open question for Eren
Microphone permission as its own step in the meeting (5, drawn), or asked the first time he taps the bot to speak (merges 5 into 7: three questions become two, but the first talk starts with an iOS alert)?

## Shots
`node sketches/flow/shoot_whiteboard.js` writes `shots_whiteboard/` (390×844 and 1440×900, plus the full board) and reports console errors (none on 2026-12-01).


Whiteboard artifact: https://claude.ai/artifact/DhSB9WXCjKKtNc69t8SLsK (published 2026-12-01; waits for his verdict).
