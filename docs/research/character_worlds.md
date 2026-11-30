# Character, worlds, onboarding: directions

Research for dictation 52 (`docs/eren/2026-11-30_dictation_52_character_worlds_onboarding.md`). Nothing here is built
or decided. Judged against relief ("Söyle, unut, ben tutuyorum"), the no-guilt rules, his quality-over-count rule
(DL §40: the plain ball stays; wardrobe and variants were rejected as low quality), dark only (DL §2, EYE), the
assistant contract (`docs/research/assistant.md` §1) and the quality gate. Reading kept from the dictation: "each one
should create a wow effect, not be a small change" (to confirm, question 1).

## 1. Character

**Recommendation: one well-made character, not selectable. No presets, no dial.**

Why not presets or a dial. Presets are the wardrobe problem again: several characters, each thinner than one.
A dial ("more chatty / more quiet") hands him a design decision about the app instead of unloading his head,
and every position of the dial must still pass the contract (two sentences, no praise), so the real range is
small anyway. Bonding comes from consistency: the same someone every time, who gets him right. Tradeoff: some
people would like a warmer or funnier voice; this is a one-person app, so we tune the one voice to him instead.

**What the character consists of here:**

| Layer | What it is | Where it lives |
|---|---|---|
| Temperament | calm, dry-warm, slightly curious; unhurried; never impressed, never worried | system prompt (character sheet) |
| Voice | short everyday Turkish, "sen", plain verbs, his own words echoed back ("annen", not "annenizi arama görevi") | system prompt + contract |
| Habits | says where it put things; one question at a time with ready answers; says "duruyor" when something waits | contract (exists) |
| What it notices | what keeps moving, what fits where, the time of day, the thing carried for long that finally closes | prompt + code facts in `messages[0]` |
| How it remembers | only facts he said yes to (`remember`, max 20); it uses them visibly in proposals ("akşamları rahat çalışıyorsun diye") | exists in the design |
| Motion | leans in to listen, small nods at his pauses, an exhale-settle when placing ends, heavier eyelids at night, one rare reaction | bot rig (parked, §43) |

The rule that keeps the assistant's job: **personality never takes its own turn.** Every line carries a fact, a
placement or an offer; the character is in how that line is said and what it chose to notice, never in an extra
sentence. Most of the character is in motion and timing, as the design brief already says (§4).

**Must not vary, ever:** no praise or verdicts, no lateness or debt words, no counts of misses or of things, no
history or streaks, no orders or coaching, no "görev", no "!", no emoji, nothing about itself as an AI, one
question per turn, nothing changes without his yes. Humour is allowed only as dryness inside a useful line, never
at his expense, never when something presses.

**Three exchanges (recommended direction):**

1. He, tense: "ya yine her şeyi unuttum" → Bot: "Ben unutmadım, hepsi yerinde. Bugüne bakalım mı?"
   `[Bugünü aç]` `[Sonra]`. *(Motion: comes close, one slow nod. Reassurance first, then the next step.)*
2. He: "sabahlara hiçbir şey koyma, kafam çalışmıyor" → Bot: "Tamam, sabaha koymam. Bunu aklımda tutayım mı?"
   `[Tut]` `[Bu seferlik]`. Days later: "bu hafta raporu nereye sıkıştırırım" → "Akşamları rahat çalışıyorsun diye
   salı ve çarşamba akşamına koydum. Böyle mi?" `[Evet]` `[Hayır]` `[Başka]`. *(Being known is the bond.)*
3. He: "burs formunu sonunda gönderdim" → Bot: "Burs formu kapandı." *(No "finally", no "well done". The
   character shows in the body: the "whole" sound, the mark presses, and the ball does its one rare small settle,
   a longer exhale than usual. The design brief's "rare small surprise" is motion, not words.)*

**Naming.** Recommendation: **he may name the bot; it is optional and the default is no name.** The name is used
by him ("Pamuk, yarını planla") and by the model to know it is addressed; the bot never says its own name and the UI
shows it only in Settings. A given name creates ownership cheaply and costs no quality. A name chosen by us is a
brand decision and risks feeling like a mascot; "no name" is fine and stays the default.

**His name.** Keep the current rule (the assistant never uses his name). In short system lines a name reads like a
teacher calling on you or a marketing mail, and that is the opposite of the calm hand. Do not ask for his name in
onboarding. Revisit only if, after living with the character, he feels it is cold; then allow it in one place at
most (the opening line after a long absence), never in proposals or notifications (question 4).

## 2. Worlds ("ortam")

**A world = palette + ground material + light behaviour + bot tint; sound timbre later.** Layout, type, marks,
motion, copy and behaviour never change. A world is the room the same app lives in.

**What makes it a real change, not a tweak:** it must change at least three of palette, ground, light behaviour.
A hue swap on the same light is a tweak (this is also why the mood slider of DL §34 should be replaced by worlds,
question 5). The strongest differentiator is light behaviour (caustics vs diffuse drift vs low glow), and it is
also the most expensive: each new light function is new shader work that must reach the current light's level.

**How many for a first version: three at most, and only those that pass.** Build one new world first (Lagün) as
the test of the whole system. Ship fewer rather than a weak one.

| World | Feeling | Ground | Light behaviour | Palette family | Bot | Risk |
|---|---|---|---|---|---|---|
| **Erik ve kayısı** (now) | warm, held, evening | flat clay | sea-floor swell, warm caustics | plum, apricot, cream | apricot | none; it is the bar |
| **Lagün** (his) | cool, open, breathing out | fine wet sand with faint ripple marks | shallow-water caustics from above, brighter at the top, slow swell | deep teal night → aqua light, sand cream | shell sand or kept apricot | becomes "the same light in blue"; sand area and sky area lose contrast |
| **Sis** | hushed, soft, early morning | velvet (exists as floor 5) | no caustics: slow drifting diffuse banks of light | slate blue-grey, sage, pale pearl | pale sage | can read as empty or grey (EYE: "no soul") |
| **Kor** | safe at night, fireside | warm stone / terracotta clay | low glow from below, very slow breathing, no flicker | deep brown-red, amber, butter | butter | flicker reads as alarm; close to the rejected "too pink" Akşam kızıllığı |
| **Yosun** | grounded, shade under trees | moss-soft velvet | dappled light through leaves, slow drift | deep green, moss, sage, cream | cream | green was "doubtful" for him (DL §32); leaf shadows can look like traceable shapes |

**The conflict with dark only.** His example (light blue, aqua, sand, waves) is a daylight beach, which is a light
theme. Every world must be a dark room: Lagün is a lagoon at dusk or under deep water, with the light coming down
onto sand, not a sunny beach. If he actually wants a light world, that breaks a founding rule and needs his
explicit call.

**The conflict with area colours and marks.** Areas are identified by shape and colour (lilac, butter, rose, sky,
sand, apricot). On a teal base the sky area weakens; on a sand floor the sand area does; on Kor the apricot and
butter areas merge with the room. Recommendation: area hues keep their identity in every world (he learns them
once), and each world may set only a small lightness offset per area, checked by an automatic contrast test (OKLab
lightness and hue distance of each area against the plate ground and against each other, plus fg on every plate).
A world that fails the test does not ship. The state recipes (plate = surface 88 % + area, etc.) stay as they are
and recompute per world.

**How tokens carry a world.** Split `design/tokens.json` into an invariant base and `worlds.<id>`:

| Stays in base (never per world) | Becomes per world |
|---|---|
| space, radius, type, frame, layout, hit, z | ink, surface 1–3, fg 1–4, on, line, line-2 |
| motion springs, stagger, interruption rules | room top / mid / deep, light, glow, accent |
| marks geometry, leaf geometry, area identities | cream parts (popCard, menu, leaf top/bottom), scrim and veil tint |
| state recipes (formulas), contract copy | bot body colour (+ rim and shadow derived) |
| sound and haptic timing | shader uniforms (swell, scale, speed, warmth, mask), floor tile, light function id |
| | area lightness offsets (small, tested); later: sound filter |

`generate.py` then emits a `World` struct with one static instance per world; views read the current world from the
environment instead of fixed `Tokens.Color` constants. Note the pipeline break: today every token is extracted from
the frozen skeleton, which has one world. New worlds are authored by hand in tokens (`src: hand`) and their goldens
are the native captures Eren approves, not browser shots. Also: native today draws only the flat clay floor; sand and
velvet need the raw tile decode noted in `LightView.swift`.

## 3. Onboarding

**Recommendation: three screens, then the real stage. Under a minute. Everything skippable except the permission
prompt, which he may deny.**

| # | Screen | Asks | Skip |
|---|---|---|---|
| 1 | **Ortam** | Full-screen live world with the bot in the middle and a dim sample home (header line, two rows). He swipes sideways; the world morphs under his finger. "Bunu seç". | default Erik ve kayısı |
| 2 | **Ad** | Bot: "Bana bir ad koymak ister misin?" one field; "Adsız kalsın". | yes |
| 3 | **Ses** | Bot: "Konuşunca dinlerim. Ses telefondan çıkmaz." then the two iOS prompts (microphone, speech recognition). | deny → typing door stays |
| — | **İlk söz** | The real stage, not a screen of onboarding: "Şu an aklında ne var?" He says one thing; it lands on the home with the placing tour and the "held" sound. Onboarding ends inside the app. | "Sonra" opens the empty home ("Bugün açık.") |

**API key while testing:** debug builds only, a plain key screen before the first utterance when the Keychain has
none (same field as Settings, DL §50). Without a key the first words are held in the queue and the bot says
"Söylediklerin duruyor." Release builds never show it.

**His swipe idea, honestly.** It is the right wow and it is not single-use: the same component becomes the world
picker in Settings. Two risks: (1) a carousel that slides pages reads as a website; it must be one scene whose
uniforms and colours interpolate in OKLab on the `scene` spring, following the finger and interruptible, never a
cut or a flash (gate 9). (2) The worlds must exist at full quality before onboarding can exist; onboarding is the
last thing built, not the first. The sample rows are there so he judges each world with real content, which is the
readability check built in; they fade out when he chooses.

**The first minute should feel:** curious (a world that moves when he touches it), asked very little, then the
first unload and the settle. No welcome text, no feature tour, no tutorial cards; gestures are learned in use.

## 4. Order and cost

1. **Character first, on the device (cheapest).** Write the character sheet into the cached system prompt next to
   the contract; add the optional bot name. No visual work. He judges by talking to it for a day. Bot motion
   changes wait until he un-parks the bot (§43).
2. **Lagün as one browser sketch** (`sketches/worlds/`, standalone; the skeleton stays frozen). It reuses the exact
   GLSL in `design/reference/assets/`, so whatever uniforms he likes port line by line to the native shader.
   **The smallest sample:** one phone-size page, two worlds only (Erik ve kayısı and Lagün), the real home on top
   (header, day line, rows with all six area marks, the bot), swiped by finger. He sees wow and readability at once.
3. **If yes:** token split, `World` in generated Swift, Lagün native, contrast test in `test_design.py`.
4. **Third world** only after Lagün holds at the current level.
5. **Onboarding, native** (it needs real permissions, the stage and the worlds).

**Wait:** sound per world, more than three worlds, Yosun (green doubt), any light world, a personality dial.

## 5. Open questions for Eren

1. "Wow etkisi yaratmamalı": did you mean each world must wow (our reading), and is shipping fewer worlds fine if one does not?
2. In other worlds, does the bot keep its apricot or take the world's colour?
3. Do you want to name the bot, or should it stay nameless?
4. Should the app ever call you by your name, and if so only in the opening line after a long absence?
5. Do worlds replace the mood slider of DL §34?
