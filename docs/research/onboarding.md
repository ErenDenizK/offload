# Onboarding research

Question: how do strong mobile onboardings work, and which rules apply to Offload's first run (bot born, named, world picked, first thing spoken)?
Verification note: nngroup.com could not be fetched in this session; NN/g figures below come from search snippets and are marked. Apple HIG Onboarding was read in full.

## Rules

1. **Make it fast, fun and optional.** Apple: "design a flow that's fast, fun, and optional"; if you teach too much people are overwhelmed and remember less.
   [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
2. **Teach by doing, in a safe space.** Apple: people retain more when they perform the task than when they view instructions; let them "safely test an action". This is the case for the stage skit and for a real first utterance.
   [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
3. **Tutorials do not improve task success.** NN/g study (70 people, 4 apps): tutorial group 91% success vs 94% without; tasks rated harder; users often skip. Use only for what is truly new. (Figures from snippets, unverified at source.)
   [NN/g, Mobile tutorials](https://www.nngroup.com/articles/mobile-tutorials/) · [NN/g, Mobile-app onboarding](https://www.nngroup.com/articles/mobile-app-onboarding/)
4. **Let people reach value before the account/commitment wall.** Duolingo moved sign-up after the first lesson; its growth lead says this significantly raised sign-ups. Exact lift not found; a "+20% DAU" claim is from a secondary summary, unverified.
   [First Round, Duolingo A/B tests](https://review.firstround.com/the-tenets-of-a-b-testing-from-duolingos-master-growth-hacker.md) · [Taplytics](https://taplytics.com/blog/duolingo-ab-test-onboarding)
5. **Creation raises attachment, if finished.** IKEA effect: self-assembled items valued more (63% more willingness to pay, working-paper figure); the effect vanished when tasks were abandoned or destroyed. So keep creation short and make it always completable.
   [Norton, Mochon, Ariely 2012](https://dash.harvard.edu/handle/1/12136084) · [SSRN](https://papers.ssrn.com/abstract=1777100)
6. **Character-first creation is proven in companion apps.** Finch opens with choosing and naming the pet and a trait, then asks setup questions. Its full flow is long (36-46 screens by source), so copy the opening, not the length.
   [ScreensDesign, Finch](https://screensdesign.com/articles/finch-app-onboarding-design/) · [Pratt IXD critique](https://ixd.prattsi.org/2026/02/design-critique-finch-self-care-pet-ios-app/)
7. **Postpone nonessential setup; ship defaults.** Apple: reasonable defaults so people can start at once. Applies to theme details, notifications, anything beyond the first utterance.
   [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding)
8. **Ask permission where the app cannot work without it, with the reason; otherwise at first use.** Apple: if data is needed before the app functions, fold the request into onboarding and show the benefit; avoid launch-time asks otherwise; a custom explainer before the system alert is allowed.
   [Apple HIG, Onboarding](https://developer.apple.com/design/human-interface-guidelines/onboarding) · [Apple HIG, Privacy](https://developer.apple.com/design/human-interface-guidelines/privacy)
9. **A pre-permission screen can lift opt-in, but the numbers are vendor claims.** Reports range from 2-3x to modest; baselines conflict (iOS push 40-54%). Treat as directional. The system prompt shows once; after a denial, only Settings can fix it.
   [Batch](https://doc.batch.com/guides-and-best-practices/orchestration/how-to-improve-the-push-opt-in-rate) · [AdExchanger](https://www.adexchanger.com/data-driven-thinking/perfect-your-ios-14-opt-in-strategy-with-pre-permission-prompts-built-with-context-and-trust)
10. **Drop-off is front-loaded; the first screen matters most.** Adapty 2026: 10.2% of sessions end on screen 1; from screen 3 each screen loses 1.5% or less. Screen count matters less than the first impression and perceived effort. Short flows convert worse on revenue, but that is paywall data and not our goal.
    [Adapty, State of onboarding 2026](https://adapty.io/state-of-onboarding/report/)

Voice-first: I found no rigorous teardown. Practitioner guidance only: ask for mic when the user first tries to speak, show a visible listening state, and always give a text fallback.
[Android voice input guide](https://developer.android.com/design/ui/cars/guides/components/voice-input) (weak, automotive context)

## What this means for Offload

1. **Bot is born (no text, or one line).** The first screen carries the most drop-off, so spend it on a living thing, not an explanation (rules 6, 10).
2. **Name the bot.** One field, one line from the bot; cheap creation that starts ownership (5, 6). Offer a suggested name so it is never a blocker.
3. **Choose the world.** Full-screen picker with a default already selected and a visible "this will grow" cue; Apple says defaults, so one tap finishes it (5, 7).
4. **Stage skit (about 10 seconds, skippable).** The bot acts out hearing a thought and putting it in place; no copy beyond one line (2, 3).
5. **Mic ask, in the bot's voice, just before the first utterance.** The app cannot function without it, so it belongs in onboarding with the reason attached (8). Order: bot line, your own pre-screen with "Allow" and "Not now", then the system alert.
6. **First real utterance.** Learning by doing and first value in the first minute (2, 4). The result is the proof that "Say it, forget it" works.
7. **Hold and show.** The world gains its first object; no praise, one quiet line.
8. **API key: not in onboarding.** Dependent on whether it is the owner's own key (probably a one-time developer step); if end users need one, ask at the first moment a spoken thing needs processing, after step 5, never before the bot is born (7, 8). For the owner build, hide it in settings with a default.
9. **Everything else (notifications, extra worlds, tips) later,** as contextual hints or at first need (1, 7).

Refusal path: if the mic is declined, the bot says one line and offers "Try again" or "Skip". Try again re-shows the pre-screen only while the system prompt has never been shown; once it is denied, "Try again" opens Settings with one line of directions. "Skip" goes to a typed-entry path so the app is still usable (see voice-first note).

## Three things to avoid

- Headline plus subtitle on every screen and carousel-style feature tours (rules 1, 3).
- Launch-time or cold permission requests without the bot's reason in context, and any re-ask loop that nags after "Skip" (8).
- Making creation endless: many questions, mandatory personality traits, or goal setting as in Finch's long tail; unfinished creation removes the attachment benefit (5, 6).

## Open questions

- Is the API key the owner's alone, or does every user supply one? This decides step 8.
- Does "Skip" on the mic leave a typed path, or does the app stay locked until Settings is changed?
- Is the first utterance tested with a real person, or scripted in the skit? Real is stronger by rule 2 but needs a fallback line for silence or noise.
- No published number found for recovery after an iOS permission denial; Offload would need its own measure.
- Duolingo's exact sign-up lift and Finch's retention effect from naming were not verified.
