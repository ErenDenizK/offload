# 05 · Design method

Evidence and reference style as in chapter 04. Studies live in `sketches/<name>/` (one HTML page, a `NOTES.md`, screenshots); the story is `docs/JOURNEY.md`.

## 1. Feeling first

**Done.** Every brief, handoff and study states the feeling in one line before anything else ("Feeling it serves: relief. A clear day, nothing waiting").

**Bought.** A criterion a maker agent can apply alone, and the owner's own vocabulary: his rejections arrive as feelings ("careless", "cheap", "says nothing", "chaos, not calm").

**Cost.** A feeling does not produce a layout. A borrowed look, a single "next step" home and a dots overview were all rejected on day one, brief in hand.

**Rule.** One feeling line per surface, written first, used as the reject test. It never replaces the skeleton step.

## 2. Skeleton → verdict → look → build

**Done.** The home was found by settling structure in plain form first, then dressing one shared skeleton (DL §31) and choosing the look piece by piece on it (DL §32). The owner later named it as the method: plain structure that already feels right, cheap directions, theme afterwards; "this app taught me that" (DL §59). Two forms: a greybox on the app's real grid (real insets, gutter and type sizes, visible guides, type aligned by its ink; `sketches/empty/`), and a black-and-white board for flows (`sketches/flow/whiteboard.html`).

**Bought.** The settings greybox had all three recommendations approved in one message (D81). The empty-home greybox got "A or B, build both" in one message (T90).

**Skipped twice.** A themed settings concept: "nothing of our style… careless" (D79). A clock page built straight in the app: "looks bad because it skipped the skeleton" (T89).

**Cost.** A greybox cannot show "striking"; the flow board's notes say so.

**Rule.** No native code for a new surface before a structure verdict. Several layouts on the real grid, each with its axis logic. **The grey draft is conditional (corrected by the owner, 2026-12-11).** *What:* a grey structure draft (no colour, no material, no motion) of a surface. *Why it worked:* in Offload every grey draft followed a long conversation about that screen's direction, so grey removed the look and left only the structure question he had already framed. *Where it holds:* a screen whose direction has been talked through with him, and no approved look exists for it yet. *Where it does not:* a screen whose direction is still unclear, or a product with a look he approved; there the change is drawn on top of the approved screen. Passed to Eatmap as "make everything grey" in a prompt that had lost this context, it gave a bad result. *Never* hand the rule to another session or agent as a bare instruction; send the condition and the reason with it. *Look again:* whenever it is carried to a new project, and after the first board there. **Grey only when no look exists.** If the product (or an older attempt he says satisfied him) already has a look, draw the structure on that look, with its proportions, its type and real content (photos, real names); a grey default wireframe of a product that has a liked design reads as "soulless and generic" and was rejected within minutes in the Eatmap restart (2026-12-04). The first board is one flow, at most six frames, never the whole app. Before any board: one page of design direction in his words, with your reading of every reference he sent.

## 3. Browser sketches as studies

**Done.** One self-contained HTML page per question, built by a maker agent, screenshot-checked at phone and laptop width, with measurements in `NOTES.md`. Each page has a notes view in his language: what is tried, what works, what does not, one question. The lead reviews a contact sheet against `docs/eren/EYE.md` (his judgments written as tests).

**Rounds observed.** Object studies closed in two (deadlines, groups and works, light, settings, icon, relations) or three (material). The skeleton took ten core passes. The character: five rounds, still open. Themes: eight.

**Bought.** A verdict for the price of one page; the native build never explored.

**Cost.** Resumed makers grew huge (the character study from about 250k to 660k tokens). Round 8 of the third theme passed every measurement and looked wrong.

**Stop when:** he has picked a direction ("refine, not re-explore", DL §60); a single still of the idea does not excite him; or three rounds pass without convergence, which means the medium is wrong, not the variant.

**Rule.** One brief, one change, one page, a fresh agent that reads `NOTES.md`. The lead looks at every frame before he does; passing numbers are not the look holding.

## 4. One frozen source, tokens, themes

**Done.** Once the look was accepted the skeleton was frozen (DL §48). A script extracts its values into `design/tokens.json`; a generator writes the Swift theme; goldens and per-frame motion recordings come from the same prototype and native captures are diffed against them. Every native value is a token or a named native choice with its ledger id.

Themes ("worlds") became a system in round 5 (DL §57): a world is a material (stone, water, wood) with stops on one continuous fullness axis, every token interpolated in OKLab; two user controls. Handed over as data, with a proof that the default world equals the existing app in 154 values (DL §61).

**Bought.** Two worlds went from his verdict to his phone in one day.

**A theme worked when** it had a physical picture he could name (light on a sea floor, after his photograph), the same darkness as the others, and containers and marks retuned for it (clay-tuned plates clashed in water until "wet glass", DL §53, §57). **It failed as** a palette swap ("pale, cheap"), as a straight interpolation between two hues (green to brown passes the olive he called ugly), or without a material (grey, warm).

**The third theme.** Round 6, a green room with procedural light flecks: rejected (T90). Round 7, earth with code-drawn leaves: "drawing leaves in code does not give the quality" (T92). Round 8, his generated photographs cut into ranked leaf cells: camouflage blobs, withheld by the lead. What held was a one-evening still: whole black-and-white leaf-shadow photographs as colourless masks, colour from the tokens ("go on, denser", T93).

**Rule.** Freeze, extract, generate; never hand-copy a value. A theme is material plus one continuous axis; prove the default unchanged. When a look depends on natural detail, switch to an asset after the first failed procedural round and prove it with one still.

## 5. The character

**Rejected:** a wardrobe, eye variants, ready-made bots ("its charm is that it is not human", DL §40); hands, twice (DL §40, §57, §58); an identity accessory; a held squint; a floating hold ("like a laser"); any tilt, flip or fold toward the viewer, including props that enter or leave by lying down (DL §58, §60); growing on the stage (T85). **Kept:** a plain clay ball with tall eyes; in-plane squash, stretch, slide; pushing a thing from the side; a thinking cloud; props drawn at a fixed three-quarter view.

**Cost.** Five rounds, the largest agent context of the project, and his complaint of asking "over many prompts" and seeing nothing. A laptop was drawn facing the viewer after he had described the opposite.

**Rule.** With this owner a character is one form and few behaviours, each highly finished; count is not a deliverable. Restate any spatial instruction in one line before drawing. Settle rest presence before props: it is what he sees all day, and here it is still unruled.

## 6. Copy and voice

**Rules that emerged.** Short informal Turkish; no exclamation mark, praise, guilt or lateness word, count of misses, coaching (`docs/research/assistant.md`). A sentence is not a UI answer (the text-only deadline form "betrays the idea", DL §35). One short line per moment; a headline with a subtitle under it "looks AI-made and cheap"; a second text lives apart, lower and small (DL §63). A reply names the day it understood, so a wrong reading is visible. Facts without verdict ("Pazar geçti").

**Cost.** The first header copy was called outdated within a day; its replacement study is still unjudged.

**Rule.** Write the never-says list on day one, apply it to model output and static strings alike, grade it mechanically. Draft each screen with one line, then try to delete it.

## 7. Motion

**"Alive", in his reports.** Every change has a visible cause. Nothing vanishes: it appears, passes or moves, inner elements included (D59). What arrives on a spring leaves on it. The bot's path varies (D59). A response follows its input both ways: the voice light must fall when his voice falls (T91). A squash must not read as "a shape edited in code" (T85).

**Approach.** State commits at once, presentation catches up, so nothing blocks input and every motion can be retargeted (`sketches/iskelet/SYSTEMS.md`). In the app, one morph engine (one plate per thing; frame, corners and fill on one spring; reversible mid-flight), accepted by numbers against the prototype's recordings (DL §52).

**Worked.** The engine, after case-by-case fixes produced no morph he could see (D54): errors of 0.3 to 1.8 pt, then "morphs are generally right" (D59). **Did not.** A voice-reactive light, built and too weak to notice (T87); anything judged only on the simulator.

**Rule.** Numbers bring motion to parity; his hand decides liveliness. Ship a strength control and a before/after switch for each feel item.

## 8. Presenting work

**Formats, in order.** A large workbench: "too big, nothing fits" (DL §19). A whiteboard of small coded frames side by side, dictated against by code: this became the review method. The notes view: he does not read it; each option must show on its face what to judge (DL §35). "At most three options, the rest folded": reversed the same day into everything visible in tiers, "look here / similar / probably not" (DL §39). In the app: developer switches for A/B (two empty homes; worlds and fullness).

**Fastest verdicts:** a still proof sheet (wood, one message); a greybox board with a marked recommendation; a build on his phone with an item-by-item list of what arrived.
**Ignored or missed:** the notes view; numbered lists of open questions (DL §32); links sent while other pages were open (two studies re-sent, T83).

**Rule.** Small coded frames side by side; the recommendation marked; one question whose answer changes what is built; at most two pages waiting; anything about feel as a switch on the phone.

## 9. Pre-show checklist (`docs/eren/EYE.md`, DL §40–§67)

Do not show work that contains:
- another product's look, or a stock platform control beside custom ones;
- guilt, praise, red, a count of misses, an exclamation mark;
- anything tilting, folding or flipping toward the viewer; hands; a held squint;
- decoration without readable meaning (beads, edge glow, chevrons);
- a sentence doing a UI's job; a subtitle stacked under a headline;
- a drawer, bottom sheet or panel; a control added to the home;
- more than two type sizes; unequal widths; hair-thin parts;
- an effect in only part of the screen;
- a jump, a cross-fade where a morph belongs, a vanishing element, blocked input;
- many variants, none finished;
- test controls inside the component;
- a new surface with no greybox behind it.

Likes: a physical material he can name; warm tones on a dark base; small and dense with air; one primitive doing several jobs; things opening from their own place over a blurred home; a gesture that teaches itself and still has a visible control (DL §66, §67).

## Method → verdict

| Method | Verdict | Evidence |
|---|---|---|
| Feeling line per surface | USEFUL | Reject test; no help with layout |
| Greybox on the real grid | ACCELERATED | Settings, empty home: one message each |
| Black-and-white flow board | USEFUL | Cannot show "striking" |
| Skipping the skeleton | WASTE | Two outright rejections |
| One HTML study per question | ACCELERATED | Object studies closed in 2–3 rounds |
| Maker self-measurement | USEFUL | Caught contrast; missed round 8's look |
| Lead review against EYE.md | PAINFUL BUT NEEDED | Withheld a regressed round |
| Notes view | NEUTRAL | He does not read it (DL §35) |
| Resuming one maker | WASTE | 250k → 660k tokens |
| Frozen source → tokens → code | ACCELERATED | Default proven unchanged in 154 values |
| Theme = material + axis | ACCELERATED | Verdict to phone in a day |
| Procedural organic imagery | WASTE | Three rejected rounds |
| Texture as mask, still first | ACCELERATED | Direction accepted in one message |
| Character variants and props | WASTE | Wardrobe, hands, accessory all closed |
| Never-says copy list | USEFUL | Mechanically gradable |
| Morph engine by numbers | ACCELERATED | Replaced failed case-by-case fixes |
| Simulator-only feel checks | WASTE | Voice light unnoticed on the phone |
| Whiteboard of coded frames | ACCELERATED | The review method from day one |
| Hiding options | WASTE | Reversed the same day |
| A/B switches in the app | USEFUL | Empty home A/B; worlds |
