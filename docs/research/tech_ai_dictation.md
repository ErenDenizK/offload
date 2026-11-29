# Technical evaluation: dictation and understanding

Date: 2026-11-29. Research only; nothing built or measured on a device. Builds on
`speech_to_text.md`, `capture_test/` (Haiku: 21/24 pass) and decision log §4, §6, §13, §28.
**[V]** read in a primary source today; **[U]** unverified (secondary, memory or estimate).
OpenAI, Soniox and 9to5Mac were unreachable from this session, so their facts stay [U].

## Summary (one screen)

**A. Dictation.** Start with Apple's on-device `SpeechAnalyzer` (`SpeechTranscriber` if the
iPhone lists Turkish, else `DictationTranscriber`, which has punctuation and word bias). It is
free, offline, private and shows live words. Keep one cloud streaming vendor (Soniox first) as
the planned upgrade if Apple misses the bar on Turkish with English words, which is likely.
*Confidence: medium on the route, low on Apple passing the bar.*

**B. Understanding.** Use the Claude API with `claude-haiku-5-5` and one structured-output call
per utterance: the app sends now, a compact list of current things and the transcript; the model
returns operations plus one short `say` line; Swift code validates and applies them, and Swift
code (not the model) does the date math and the daily split. Sonnet 5.5 only for re-planning.
Apple's on-device model is not the core (4096-token window, Turkish quality unknown).
*Confidence: high on Claude + Haiku + structured output; medium on Haiku alone being enough.*

**C. Path.** Mac bench (no app) → bare device probe → pure-Swift core on Linux → the slice.
**Three decisions for Eren:** (1) If Apple misses the bar, may we open one paid speech account?
(2) Keep the Anthropic key in the phone's Keychain (log §6), or add a tiny proxy so it never sits
on the phone? (3) Free Apple ID signing (re-install weekly) or the paid Developer Program?

## A. Dictation: what exists today

- iOS 26 `SpeechAnalyzer` has two on-device modules: `SpeechTranscriber` ("general purposes")
  and `DictationTranscriber` ("same models as system dictation… older devices"). [V]
- Live words: `ReportingOption.volatileResults` (tentative, then finalized) and `.fastResults`. [V]
- Punctuation: only `DictationTranscriber` lists `TranscriptionOption.punctuation` [V]; whether
  `SpeechTranscriber` punctuates by itself is [U]. It matters little: the parser reads meaning.
- Word bias: `DictationTranscriber` takes `AnalysisContext.contextualStrings` and custom
  vocabulary (`SFSpeechLanguageModel`) [V]: names, "Coffs", course codes.
- Turkish: locales are known only at runtime (`supportedLocales`, `supportedLocale(equivalentTo:)`)
  [V]. Nothing confirms `tr-TR` for `SpeechTranscriber`; forums show some languages return nil
  or are listed but fail [U]. `DictationTranscriber` likely has Turkish, as system dictation does [U].
- Not usable on the Simulator [U]; long audio is a stated use (WWDC25-277) [V].
- macOS 26 has the same API, so accuracy can be benched on Eren's Mac from files before any
  iPhone build [V; the Mac's locale list may differ, U].

| Option | Turkish | TR + EN words | Live words | Offline | Cost / hour | Privacy | Beginner effort |
|---|---|---|---|---|---|---|---|
| Apple SpeechTranscriber | Check on device [U] | One locale; EN words likely spelled Turkish [U] | Yes, volatile [V] | Yes | Free | Audio never leaves | Low |
| Apple DictationTranscriber | Likely [U] | Same, plus word bias [V] | Yes [V] | Yes | Free | Same | Low |
| Cloud: Soniox real-time | Yes [U] | Vendor claims switching [U] | Yes [U] | No | ~0.12 USD [U] | Audio to vendor | Medium (WebSocket, 2nd key) |
| Cloud: ElevenLabs Scribe v2 RT | Yes [U] | Best in a non-Turkish benchmark [U] | Yes [U] | No | 0.22–0.39 USD [U] | Audio to vendor | Medium |
| Cloud: OpenAI transcribe | Likely [U] | Unknown | Yes, deltas [U] | No | ~0.27 batch, ~1 live [U] | Audio to vendor | Medium |
| Local Whisper (WhisperKit) | Yes [U] | Partly [U] | Weak; good streaming is paid Pro [V] | Yes | Free | Stays | High (600 MB model, heat, package) |

No option is proven on Eren's speech. Apple alone is free, offline and live at once, so it goes
first (§28); its likely weak point is exactly the §4 requirement (English words mid-sentence).
Local Whisper costs the most effort and has no good live words: not for the app, but a free
accuracy reference in the Mac bench if Eren allows the install.
Words are not the product; things are. A wrong filler word costs nothing; a wrong time, number,
name or a lost "değil" breaks a thing, and Haiku already repairs some mis-hearings (capture rule
8). So the test scores the words and the things built from them.

### Testing with ten recorded sentences

Sentence mix as in `speech_to_text.md`, each with Eren's intended text; voice files never in
the repo. (1) A Swift command-line tool on the Mac lists Apple's locales, feeds each file at
real-time pace to both transcribers (with a short word list) and logs volatile and final text
with timestamps. (2) Run each Apple transcript and each intended text through the capture
prompt; compare the things. (3) Say 3 sentences live on the iPhone; measure lag from a screen
recording. (4) Only if Apple fails: the same files through one cloud vendor (cents).

**Good enough** (all must hold):
- Word error rate 10% or less on average after normalising case, punctuation and number forms.
- Zero wrong times, dates or numbers; at most one meaning-breaking error in total.
- At least 8 of 10 English words come out usable after the Haiku pass.
- The things built from the transcript equal the things built from the intended text in at
  least 9 of 10 sentences.
- First live words within about 1 s of speaking; final text within about 2 s after he stops.

## B. Understanding: what exists today

**Apple Foundation Models.** `SystemLanguageModel`, guided generation with `@Generable` /
`@Guide` (constrained sampling: output always parses), a `Tool` protocol [V]. 4096 tokens per
session for instructions, schema, tools, prompt and answer; `contextSize` and `tokenCount(for:)`
since 26.4 [V]. Turkish joined Apple Intelligence in the November 2025 update, iOS 26.1 [V, Apple
staff forum reply]. Needs an eligible iPhone with Apple Intelligence on and a supported Siri
language [V]. Quality on rambling Turkish: unknown [U]. Our capture prompt is ~1,000 tokens
before any things or transcript, so the window is tight.

**Claude API.** Current prices (official page, read today): [V]

| Model | Input / MTok | Output / MTok | Cache read / MTok | Use |
|---|---|---|---|---|
| `claude-haiku-5-5` | 0.10 | 0.50 | 0.01 | Every utterance (capture, commands) |
| `claude-sonnet-5-5` | 2.00 | 10.00 | 0.10 | Re-planning a spread work, hard asks |
| `claude-opus-5-5` | 4.00 | 20.00 | 0.20 | Not in the app |

Structured outputs (`output_config.format`, JSON schema) and strict tools work on Haiku 5.5:
enums, nested objects, `date` / `time` formats yes; recursion, `oneOf`, min/max no [V]. Caching:
5-min write 1.25x, 1-h write 2x, reads 0.1x on Haiku [V]; minimum prefix 512 tokens [U]. No
official Swift SDK, so the app uses `URLSession` and server-sent events for streaming [U].

| | Apple on-device | Claude Haiku 5.5 | Hybrid |
|---|---|---|---|
| Turkish rambling | Unknown, small model [U] | 21/24 clean on our cases [measured] | Claude for capture |
| Structured output | Guaranteed by constrained sampling [V] | Guaranteed with schema [V] | Both |
| Room for context | 4096 tokens [V] | Plenty | |
| Latency | No network; speed on device unknown [U] | ~1–2 s for a short answer [U, measure] | |
| Offline | Yes | No | Simple commands offline |
| Cost | Free | Cents a month (below) | |
| Privacy | Text stays | Text goes to Anthropic | |
| Effort | Low API, high prompt-fitting work | Low | Two prompt sets to keep in step |

Claude Haiku is the core, Sonnet the planning route. On-device may later help offline with short commands ("bitti", "bugün değil") if a test shows good Turkish; not V1 (§13).

### Schema of a thing (stored in SwiftData; the model sees a compact form)

`id, title, kind (thing | timed_thing | appointment | routine), status (open | done | dropped),
due, day, time, partOfDay (sabah | öğle | akşam | gece), measure ({hours} or {steps}), shares
([{date, hours | step, done}]), group, place, waitingOn, repeat, note, span, createdAt`. Swift
computes `shares`, never the model. The model sees ~25 tokens per open thing (id, title, kind,
due, day, today's share).

### Operations (one JSON schema, an `ops` array plus `say`)

`create`, `update` (title, due, day, time, measure), `move` (day, or null = "bugün değil", the
app picks), `complete` (thing or today's share), `progress` (hours), `drop` (`scope: share |
whole`; "bütün işi sil" = whole), `skip` (one routine date), `group`, `wait`, `ask` (2–4
choices), `undo`. One schema, not a tool loop: one answer per utterance, the app runs every op.
Tools earn a place only if the model must look things up (the log). Swift checks each op first:
the id exists, dates are real, at most one `ask`, nothing touched outside the ids sent.

### Voice, uncertainty, dates

- **Short, in the app's voice.** `say` is its own field; the prompt gives one pattern per op
  ("Duydum." for venting, "Bugünlük kaldırdım." for a move) and the CLAUDE.md rules. Swift
  rejects a `say` with "!" or two sentences and uses a template line for that op instead.
- **"Anlamadım".** Nothing usable → no ops, "Tam anlayamadım, bir daha söyler misin?", words
  stay on stage. Target unclear → `ask` with choices (c16). A request to the app, not a task →
  ask (c22). The transcript is saved before the call, so nothing is lost.
- **Turkish dates.** The model never does calendar math. The prompt carries "now" with weekday and
  a 14-day table ("yarın = Pzt 30 Kas"); the model copies a date from it, Swift rejects others
  unless a date was spoken. "Akşam" sets `partOfDay` only; "pazara kadar" is `due`, not `day`.
  "Haftaya salı" waits on Eren (c04).

### Cost per day for a heavy user (estimate)

Assumed: 30 utterances a day; per call ~1,500 cached prompt tokens, ~1,500 of things and
transcript, ~300 out; thinking off or low (Haiku 5.5 thinks by default, billed as output).
Haiku: 30 × (1,500 × 0.01 + 1,500 × 0.10 + 300 × 0.50) / 1M ≈ **0.01 USD a day** (0.014 with no
cache). Sonnet, 3 re-plans × (5,000 in, 800 out) ≈ **0.05 USD**. Soniox at 20 min ≈ 0.04 USD [U].
Heavy end ≈ **0.10 USD a day, ~3 USD a month**; the unused 200 USD credit lasts years. Confirm
from `usage` in the slice.

### Where the key lives (no key in the repo or the build)

| Option | How | Effort | Risk left |
|---|---|---|---|
| Own key in Keychain (decided, §6) | Entered once, checked with a cheap call, stored `ThisDeviceOnly`, never synced | Low | Readable on a compromised phone; cap it with a separate key and a monthly spend limit in the Console |
| Tiny proxy (e.g. Cloudflare Worker, free plan 100k requests/day [V]) | Key lives as a server secret; app sends a per-device secret; App Attest later | Medium (JS file, account, deploy) | Transcripts pass a second company; one more thing to keep up |
| Short-lived client tokens from Anthropic | Not found in the docs I read | — | [U]: do not plan on it |

For one owner and friends with their own keys, Keychain is enough; a proxy pays off only if friends use Eren's key.

### Offline and failure states (the UI already has them)

| Situation | What happens | Existing state |
|---|---|---|
| No network, Apple Turkish present | Live words as usual; transcript queued; things appear when online | product_logic #9, prototype moment 10 |
| No network, no Apple Turkish | Record audio to file; "Sesini tutuyorum"; transcribe later | speech note, capture flow step 3 |
| Key missing, invalid or out of budget | Capture keeps words; bot says understanding is paused | product_logic #58 |
| Slow answer (1–3 s) | Calm waiting state; words stay on stage | prototype moment 9 |
| Unclear input | `ask` choices or "Tam anlayamadım" | product_logic #6, #51 |
| Wrong change | "geri al" or undo on the log line | product_logic #53 |
| Invalid op from the model | Dropped by Swift; the rest applied; logged for the prompt | new, invisible |

## C. Staged path to a real iOS build

Smallest slice: tap bot → Apple live words on a plain stage → stop → transcript saved → one Haiku
call → things in a plain list on home → bot line. No polish; the design comes from V0.
Mockable: speech (replay a file, or typed text into the same stage), the model (the 24 saved
answers in `capture_test/outputs_haiku.jsonl`), "now" (injected clock), network loss (a toggle).
Needs his Mac: Xcode, the bench, signing. Needs his iPhone: Turkish locale list, live lag,
microphone, haptics while recording. Pure Swift logic builds and tests on Linux in the cloud.

1. **Mac bench.** Ten recordings; a Swift script on his Mac runs both Apple transcribers and the
   capture prompt; score against the bar. Outcome: Apple yes or no.
2. **Device probe.** A bare iPhone app: list locales, live volatile words, audio to a protected file.
3. **Core in pure Swift (Linux).** Thing model, op schema, validator, date table, share planner;
   tests from the 24 capture cases with mocked answers.
4. **Claude client.** Keychain key entry and check, one structured-output call, timeouts, error
   states, `usage` logging for real cost.
5. **The slice on device.** Stage → SwiftData → call → home list → bot line; offline queue.
6. **Follow-ups.** Thing ids sent with each call; "bugün değil", "bitti", "bütün işi sil", undo;
   capture cases plus ten command cases.
7. **Speech with data.** If step 1 failed, add Soniox behind the same stage interface; Apple
   stays the offline draft.

Risks: no Turkish in `SpeechTranscriber`; Apple failing on English words; Haiku misjudging intent
(c22); model updates shifting answers (keep the capture test as a regression run); the key on the
phone; weekly signing expiry; macOS CI minutes if the repo stays private; dictations over a
minute (chunk the call, keep the audio).

## Open decisions for Eren (one line each)

1. If Apple's speech misses the bar, may we open one paid speech account (Soniox first; test cents, then ~0.12 USD/hour)?
2. Keep your Anthropic key in the phone's Keychain with a spend limit, or set up a small proxy (a free account) so it never sits on the phone?
3. Free Apple ID signing (re-install every 7 days [U]) or the paid Developer Program (~99 USD a year [U], needed for TestFlight)?
4. May the Mac bench install a local Whisper model as a free accuracy reference, or Apple only?
5. When online, is it fine that your voice goes to a speech company (only if we add one) and the text to Anthropic?
6. "Haftaya salı" on a Saturday: the coming Tuesday or the one after (capture case c04)?
7. Which iPhone do you use, and is Apple Intelligence on with Siri in Turkish? (A fact, not a choice; it decides the later offline helper.)

## Sources (read 2026-11-29 unless marked)

- Claude [V]: https://platform.claude.com/docs/en/about-claude/pricing , https://platform.claude.com/docs/en/build-with-claude/structured-outputs
- Speech [V]: https://developer.apple.com/documentation/speech/speechtranscriber (and its `reportingoption`, `transcriptionoption` pages), https://developer.apple.com/documentation/speech/dictationtranscriber (and `transcriptionoption`), WWDC25-277 https://developer.apple.com/videos/play/wwdc2025/277/
- Speech forums [U]: https://developer.apple.com/forums/thread/802969 , /797835 , /795924
- Foundation Models [V]: https://developer.apple.com/documentation/foundationmodels/systemlanguagemodel (and `contextsize`), https://developer.apple.com/documentation/foundationmodels/generating-swift-data-structures-with-guided-generation , TN3193 https://developer.apple.com/documentation/technotes/tn3193-managing-the-on-device-foundation-model-s-context-window , Turkish staff reply (Nov 2025) https://developer.apple.com/forums/thread/805378
- [U, search snippets]: https://support.apple.com/121115 , https://developers.cloudflare.com/workers/platform/limits/
- Vendor facts (Soniox, ElevenLabs, OpenAI, WhisperKit): `speech_to_text.md`, 2026-11-28 [U]. Our numbers: `capture_test/results_haiku.md`.
