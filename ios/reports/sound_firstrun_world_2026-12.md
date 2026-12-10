# Sounds today: the first run and a change of world (ROUTE queue 19)

Read from the code at 581dff8 (Feedback.swift and every `Feedback.shared.play` call). Only five WAVs exist:
tick, whole, drop, listen, held. `land` and `selection` are haptic only, never a sound.

Rules that apply everywhere:

| Rule | Value |
|---|---|
| Sound category | ambient, mixes with his audio, follows the silent switch |
| While the mic listens | no sound, no haptic |
| Between two sounds | at least 0.25 s; a new sound ducks the old one by 9 dB |
| Variation | ±1.5 dB, ±3 % pitch |
| Late at night (23–05) | −6 dB; held → tick |
| Switches | Settings › Ses: sounds and haptics, both on by default |

## First run

| Step | What happens | Sound | Haptic |
|---|---|---|---|
| intro, asleep | Deeper breath every few seconds | none (by design, §7.1) | none |
| Touch on the sleeping bot | It wakes | none | selection, twice: pressTap's touch-down and touchedBot's own (likely one too many) |
| waking, show (4 beats) | Announcement for VoiceOver only | none | none |
| show, name | Touch moves on (pressTap); the name is saved from the keyboard, then the bot's settled cue | none | selection on a touch; none on save |
| world | Picker opens itself; swipes and the fullness step | none | selection on the step button and "Tamam" (press) |
| voice | Its buttons (pressTap), then the mic permission (system dialog) | none | selection per touch |
| firstThing, start talking | Listen sound, the mic opens 0.26 s after it | **listen** | listen |
| firstThing, listening | — | none (mic on) | none |
| firstThing, words whole | Bot nods | none | none |
| Placed | One contact by outcome: closed → tick, closed work → whole, dropped → drop, else land | usually none (an add is `land`) | land |
| Tour | Each thing landing | none | land, per thing |
| Held for want of a key → key step | Held sound suppressed while the key step shows | none | none |
| Held for another reason → done | — | **held** (tick at night) | held |

So in a first run with a key the user hears one sound: the listen sound. A first sentence that adds
(the usual case) places in silence, with haptics only.

## A change of world

| Path | Sound | Haptic |
|---|---|---|
| Picker swipe (adoptWorld) | none | none |
| Fullness step button | none | selection (press) |
| "Tamam" / close | none | selection (press) |
| The fade itself (changeWorld, spring or reduced fade) | none | none |
| Settings › Ortam row (opens the picker) | none | selection (press) |

No sound belongs to a world, and no sound changes with the world (the WAVs and their levels are the same in
every world).

## Not covered

- Volumes were not measured on the phone; the peak levels are the token file's (tick −30.4, held −32, whole −34,
  listen −35.8, drop −37.9 dBFS).
- The typed path in the first run: no listen sound (no mic); the rest is the same.
