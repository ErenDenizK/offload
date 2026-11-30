# POOL: what is still open from Eren's messages

Rewritten 2026-11-30 after audit A62 (`docs/eren/LEDGER.md`), from D49 to D61; visual, motion, touch and bot rows extended to T67 by pool check A68 (`docs/VISUAL_ITEMS.md`, rows marked A68). Open items only; done items are removed.
Source ids: D59#18 = dictation 59, row 18; A62-04 = audit row. Owner: Mac (native session), lead (cloud), Eren's taste, Eren to try.
Status: open = not started; IP = in progress; built = on the build, his hand or check pending; parked.
"his check" means built and measured on the simulator, but he has not reported on the phone.

## AI system
| Item | Source | Owner | Status |
|---|---|---|---|
| One agent with tools that act (§54); live on his phone, tested with his own free-tool idea | D60#2, D60#5, A62-09 | lead | IP (uncommitted `Agent.swift`, `Conversation.swift`) |
| His failed sentences as eval cases with fake things: "duşu dünden kaldır", burs formu shown as "geçti", mis-heard duplicate Duş, three actions in one breath ("arkadaşımla kahve") | D59#2, #3, #7, #8 | lead | IP |
| Fixed list vs deadlines: where things go, explained in the reply | D59#9 | lead | IP (rules in §53, to carry into the one prompt) |
| Model tiers: Sonnet while testing, Haiku after, supervisor idea; same cases on both | D61#7, D59#5 | lead | open (design doc) |
| Design doc v2 of the AI system by independent agents; prompts: what goes where, how each thing is input | D61#3, A62-06 | lead | IP |
| Questioner agent keeps asking (what can go wrong, gains and losses, what to measure, root causes) | D61#8, A62-12 | lead | IP (first chains in `docs/research/ai_questions.md`, 809b1b4; design doc v2 still to come) |
| Processes after the architecture: testing, logging, improvement by evidence | D60#5 | lead | IP |
| Re-test "anlamadım" and the talking assistant on the agent; evidence.json never read | D51#1, D51#5 | Eren to try | open |

## Dictation
| Item | Source | Owner | Status |
|---|---|---|---|
| Silence ends dictation after 1.8 s: he has not reported | D51#3 | Eren to try | built |
| Long utterance with fillers no longer gives a bare "Duydum" | D49#5, T50#3 | Eren to try | built |

## Motion and morph
| Item | Source | Owner | Status |
|---|---|---|---|
| Morph engine: one plate per thing (fc130d9); work 1.2 to 1.8 pt, fixed entries 3 to 4 pt vs recordings | D54#3, D51#10, D53#4, D53#5, D53#6, D53#11, D53#14 | Mac | built, his check |
| Inner elements move in every open and close; nothing vanishes (calendar, texts, repeated items) | D59#14 | Mac | open |
| Work: calendar-leaf text flashes, black flash | D59#12 | Mac | open |
| Text arrivals have no clear motion; the share line on close hides instead of fading | D59#13 | Mac | open |
| Bekleyenler close passes behind the header | D59#19 | Mac | open |
| Placed highlight misbehaves on rows inside Önümüzde and Yarın stacks | D59#17 | Mac | open |
| Overview no longer locks the app | D54#5 | Mac | built (442817a, 4d486ae, 0e90729), his check |
| Top of screen fades under the status bar | D54#2, D53#10 | Mac | built (ef759c8), his check |
| Pops and strip pops tuned; carry; day bar slide with a finger | D51#8, D53#8, D59#16 | Mac | built (29dad13, b21cc8b, 83a1ed6), his check |
| Bottom blurred zone swallows taps ("Yarın" unreachable when scrolled) | D49#4 | Mac | open, no fix traced |
| "Geri al" fades and leaves; message box positions | D51#11, D53#7 | Mac | open |
| Thursday's left icon off-centre | D51#12 | Mac | open |
| Every other transformation: corners, colours, sizes, growth | A55-08, D51#15 | Mac | IP |
| Colours maybe pale | D51#13 | Eren's taste | parked |
| A68: dim and blur of pops and sheets cover the status bar too; one root rule | D64#2 | Mac | open, no commit |
| A68: bottom dark zone: measure its height against the prototype | D64#3 | Mac | open, with D49#4 |
| A68: share row "Literatür özeti" narrower than the other rows (new bug, first after the live check) | T67#1 | Mac | open |
| A68: texts shared by a strip card and its pop travel between them (fixed entries only so far); said 3 times | D53#14, D59#14, T67#2 | Mac | open |
| A68: living background reacts to gyro, touch and his voice | D64#5 | Mac, lead | open, was in no pool |
| A68: empty state with its own layout or ghost props | D64#14 | lead | open, was in no pool |
| A68: rule: things move and menus open only after the talk, when the bot starts work | D64#15 | Mac | open, was in no pool |
| A68: relations between things (this, then that) shown in the picture, not as notes | T66#2 | lead | open, needs a design study; was in no pool |

## Bot
| Item | Source | Owner | Status |
|---|---|---|---|
| Bot moves first, arrives, speaks, then options appear below it; choices above or below | D59#20, D53#12 | Mac | open |
| Bot roaming more like the skeleton and less scripted: not always the same route | D59#10, D59#21 | Mac, lead | open |
| Bot too fast, less smooth | D51#7 | Mac | IP (66cd1a7) |
| Gestures rebuilt in quality later (coffee, computer, thinking, magnifier), only the best | D56#2 | lead | open (after morph) |
| Concept sketches for the bot's reactions, in the browser first; he has seen no feedback on them (said 5 times) | D57#8, A62-04, D64#7, D64#21 | lead | sketch exists (0f6cf7a, `sketches/bot_reactions`), not shown to him: show it |
| "What happened to the bot?" liveliness step by step; show him the earlier study | D54#9, D53#13, A55-06, D52#1 | lead | open (parked) |
| A68: bot looks small, make it bigger (said 2 times) | D64#4, T67#2 | Mac, lead | open; Mac reports size vs prototype, lead proposes |
| A68: bot always on top (meaning unclear: above pops, or kept high) | T67#2 | Eren to answer | open, one question to Eren |
| A68: bot first, then sentence, then options (said 3 times) | D53#12, D59#20, T67#2 | Mac | open, front of the queue |

## Controls and copy
| Item | Source | Owner | Status |
|---|---|---|---|
| Interaction map: what tap does, what press-and-hold does, across the app (he raised touch again in T67) | D59#15, T67#2 | lead | open, no file yet |
| Press-and-hold on rows: no tilt or skew of the marks; press feedback on the plate | D59#18 | Mac | open |
| Sentences in a thing's pop are not good: copy pass with the header voice | D51#4 | lead | open |

## Worlds and onboarding
| Item | Source | Owner | Status |
|---|---|---|---|
| Round 4 container and plate treatments for Lagün and Derin deniz: his verdict | D59#23, D59#25 | Eren's taste | waiting (`sketches/worlds/round4.html`) |
| Curved light is the sea worlds' candidate; leave to user testing | D59#26, A62-07 | Eren's taste | open |
| Purple and green worlds are half-done | A62-02 | lead (maker) | open |
| Greys; forest shade with leaf shadows; sky theme (probably not) | D57#6, D57#7, A62-05, A62-08 | Eren's taste | parked |
| Area marks and the general palette change with the world: confirm the reading | D54#13, A55-11 | Eren's taste | open |
| Character: personality, name, colour; never drops the assistant job | D52#1, D52#2 | Eren's taste | IP (sheet in prompt; five questions in research) |
| Onboarding: full-screen scene, pages as worlds, name, pick a world; sideways swipe lives there | D52#4, D54#11 | lead | open (native later) |
| Each world a real wow, not a tweak: confirm | D52#5 | Eren's taste | open |
| User-facing Settings or profile | D54#14 | lead | parked |

## Logs, records and content
| Item | Source | Owner | Status |
|---|---|---|---|
| Full developer log of requests and answers on the device (never in the repo) | D59#6 | Mac | open |
| Is there a chat log in the app? The skeleton had one; report what exists | D61#1 | Mac | open |
| Usage count and every log survive an app update; eval results too; prove it | D61#4, A62-11 | Mac, lead | open |
| A screen recording per installed build, for content | D61#6 | Mac | open |
| `docs/CONTENT_LOG.md` kept current at each milestone | D61#6 | lead | IP (created 2026-11-30) |
| Phone plugged in: verify HEAD is what runs on it; keep the Mac task list current | T58#1, T58#3 | Mac | open |
| STATE says ledger through D53, decisions through §51, pool through D21: refresh | A62 | lead | open |
| His animation error list is awaited | T50#2 | Eren | waiting |
