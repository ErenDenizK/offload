# First-run flow and empty home: state for the next agent

Pages:
- `whiteboard.html`: the black-and-white onboarding whiteboard, **round 3** (a correction pass on round 2 to match §65 to §67). Round 2 was never judged; round 3 replaces it. Waits for his verdict. It is one hand-written file: `build.py` builds `index.html` only, not the whiteboard.
- `index.html` (artifact https://claude.ai/artifact/FcptxxQQM7hCAKyn7S57J9): round 1, themed and animated, never reviewed. Reference for ideas only; its structure is not approved.

## Round 3 state
Same board mechanics (pannable canvas, bot track along the top, arrows with triggers, Duygu / Bot / Sapma under each step, Turkish notes panel, "Genel bakış"). Same steps and order as round 2:

1 Uyku · 2 Uyanış ("Merhaba.") · 3 Gösteri (four wordless beats) · 4 Ad ("Bana bir isim ver.") · 5 Dünya · 6 Mikrofon (bot asks, then iOS) · 7 İlk şey · 8 Anahtar, at the moment of need · 9 Teslim · 10 Geri dönüş, boş.

### What changed in round 3 and why
- **5 Dünya follows §65, §66, §67 and `ios/.../Views/WorldPicker.swift`.** He is in his real home at full size: no zoom-out, no rim, no sheet, panel or card. Three frames: a (opens; one soft nudge toward the neighbour and back; "Tamam" not there yet), b (sideways drag: the world changes under the finger, contents stay; the world's name shows for a moment; "Tamam" appears), c (vertical drag or the left step button: fullness; the page never moves). Bottom row only: step button (three growing dots, reached ones lit) left, the worlds' dots centre (two worlds today, as native), "Tamam" right. The bot sits up top "at work". The A/B and the old "or" legend are gone.
- **"Later" pointers** (hairline + one line, not steps): under 4 "Sonra da: Ayarlar › Bot › Adı"; under 8's "Sonra" branch "Sonra da: Ayarlar › Bot › Claude anahtarı" (both exist natively in `SettingsView.swift`).
- **What goes wrong, as branches** drawn like the mic refusal (dashed line with its trigger, then the app's one line in a dashed box with its string key, then where it rejoins): 6 speech recognition refused (`speech.recognitionDenied`); 7 no on-device Turkish (`speech.turkishUnsupported`) and Turkish downloading (`speech.downloading`); 8 key rejected (`check.rejected`) and no network while the key is tested (`check.offline`); 9 no network when the first sentence is sent (`failure.offline`). In this flow the first sentence first leaves the phone after the key, so the "first sentence" offline case sits at 9. Every case had a native line; no "(metin yok)" was needed (the renderer supports it).
- **Beyond the three points, to avoid contradicting §66:** the empty home (7a, 10, and the home behind 5) is drawn as the clock page (day line, large clock, bot in its corner), the layout the empty-home study picked; A/B stays his call on the phone. Two invented lines in the notes were replaced by native ones (7: "Bir şey duymadım." `bot.nothingHeard`; 8: the rejected-key line is now the branch).

### Still as in round 2
One line per moment; second text lower under a hairline, small. The skit before the name. Key right after the first sentence, "Sonra" loses nothing. Name blank, no suggestion; user's name not asked. Bot: one size, two front-facing eyes, no hands, no tilt.

## Gaps noticed (not patched here)
- The native speech and failure lines are two sentences; longer than the onboarding one-line rule. Designing them as one set is S5 in `docs/SCREENS.md`.
- The mic refusal branch still says "Peki, mikrofon kapalı." (board copy); the app's line is `speech.micDenied`.
- No native strings yet for the onboarding's own lines ("Atla", "Tekrar dene", the bot's asks).

## Open question for Eren
Bot uyurken: senin dokunuşunla mı uyansın, yoksa birkaç saniye sonra kendiliğinden mi?

## Shots
`node sketches/flow/shoot_whiteboard.js` writes `shots_whiteboard/` (390×844 and 1440×900, plus the full board) and reports console errors (none on 2026-12-06, round 3). Step 5 at phone width: `P15_step5_pkA/pkB/pkC.jpg`; branches: `P2_branch_*.jpg`; later pointers: `P14_step4_later.jpg`, `P2_branch_keyLater_later.jpg`.


Whiteboard artifact: https://claude.ai/artifact/DhSB9WXCjKKtNc69t8SLsK (holds round 1; rounds 2 and 3 are not republished there yet).


Published 2026-12-06: round 3 is live at https://claude.ai/artifact/DhSB9WXCjKKtNc69t8SLsK (checked by the lead: step 5 frames and the branches at phone and desktop width). Waits for Eren's verdict and the waking question.
