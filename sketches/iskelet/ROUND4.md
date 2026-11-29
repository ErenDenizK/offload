# Round 4 pack — one version, built piece by piece (from dictation 13)

Source: `docs/eren/2026-11-29_dictation_13_first_review_of_themes.md`.
Read also `docs/eren/EYE.md`, `docs/design_brief.md`, `SPEC.md`.

## What Eren decided
- Minimal is out: too plain, no soul.
- One version, not four. Base: **Kil** (best texture resolution, the
  sweetest and most sincere bot, the most pleasant to look at, buttons he
  likes). Blend in **Sıcak** (warmer tones lift the heart more; text
  treatment; background blur; its day line reads as a line). From
  **Sakin**: only the background idea (something alive and beautiful
  behind, darkening gently downward) with far fewer lines, and its
  resolution. Green is doubtful.
- The theme is now fixed; its parts (palette, texture, background, light,
  motion, marks) are chosen one by one from variants of the SAME version,
  never as separate prototypes.
- Improve the skeleton so every later skin gains: structure must work
  flawlessly regardless of the skin.

## What he rejected or found broken
Skeleton (all skins):
1. Header text moves with load (lower when light, higher when full). It
   must always sit where it sits in the light state.
2. Opening the bot must NOT go to another page. It comes forward over the
   blurred home; the app does not change form. (Important.)
3. Stage history: the rows the bot produced sit too tight to each other.
4. A work with shares looks like stacked notifications whose back layers
   read brighter / in front; feels like a bug. Find the cause, fix it.
5. Group (stack) opening: the left rail snaps, so the whole feels abrupt.
   He dislikes the left rail altogether. Open and close must be one
   smooth whole.
6. Groups, works with shares and deadlines are not well understood;
   "everything stacks under everything". The FORM of these structures is
   to be prototyped in plain variants first, then animated.
7. Pop menu (opened thing): needs to be more readable.
8. Typography: titles differ in size without a clear reason (Literatür
   özeti large, Burs formu small). Limit to at most two sizes, controlled.
9. Chevrons on the right are not aligned.
10. Long scroll feels monotone, a little anxious, endless; one cannot
    predict where things are; everything is too tight.
11. Bot sometimes stutters while travelling.
Kil skin:
12. A bit colourless and monotone. Sıcak's tones lift more; he likes
    Kil's purple.
13. Colour code: every mark is a clay ball. Try other shapes (a star, an
    icon-set-like family, something else).
14. The underline highlight: disliked.
15. Day line ("17:00 Grup toplantısı · 19:00 Coffs") does not read as a
    line/flow; it did in Sıcak and in the original.
16. Deadlines do not strike the eye: one cannot tell a thing must be
    finished by a date. (No red, no guilt: EYE.md.)
17. Background: texture resolution is the best, but the shape is not good.
Liked: keyboard + microphone control structure; Kil's buttons; Kil's bot.

## Bot
- The owner must be able to customize the bot; base all on Kil's bot;
  colour palette selectable; the texture system may stay fixed.
- Not only face: body animations and small activities (thinking,
  reacting, glad, working at a laptop, having a coffee; funny, playful),
  designed on the skeleton first, under control. Lead's caution: glad is
  not praise; no confetti, nothing addressed at the owner's performance.

## Tracks (different work each; one writer per file set)
- **A. Core pass 4** (the maker who did passes 1–3): items 1–5, 7–9, 11,
  and item 3 of the list. Rail: remove it as the group's sign only if the
  form study is not needed for that; otherwise make open/close one whole
  and leave form to track B's pick.
- **B. Form study: groups, works with shares, deadlines** (items 4, 6,
  10, 16). Greybox, no skin, static plus the open state; 6–8 distinct
  forms on one sheet, each with plus/minus, the maker's pick marked.
  Output `sketches/forms/`.
- **C. Material study for the one version** (items 12–15, 17): on a fixed
  Kil-derived home frame, variant strips for palette, background
  material + light + motion, mark shapes, highlight, day line. Output
  `sketches/material/`.
- **D. Bot** (after A): customization model and body-animation set on the
  rig, based on Kil's bot. Not started in this round's first wave.

## For Eren on his return
Sheets from B and C with one specific question each; the fixed skeleton;
plain explanations (with a picture) of the tour line and OPEN items
12–17, one at a time. Ask guiding, specific questions ("how does X
feel"), not "what do you think".
