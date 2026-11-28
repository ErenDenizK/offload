# Speech-to-text for Offload: feasibility note

Date: 2026-11-28. Status: research only, nothing tested yet.
Marks: **[V]** Verified = I read the primary source myself. **[U]** Unverified = seen only in search
snippets, secondary sources, or vendor marketing. Most vendor sites were blocked from this research
session, so most vendor facts are [U] and must be checked in the test.

## Recommendation

1. Build the hybrid (option c): cloud streaming gives the live lyric words when online; the phone always records audio locally until a final transcript is saved.
2. Test first: **Soniox real-time**, **ElevenLabs Scribe v2 Realtime**, and **Apple SpeechTranscriber / DictationTranscriber (tr-TR)** as the free on-device baseline and offline draft.
3. On-device open models (Whisper, Parakeet, Moonshine) are not ready for live Turkish with English words on an iPhone; keep them as a later fallback idea.
4. Claude Haiku repairs code-switched words inside the parse call we already make, using a small personal word list. No extra key.
5. The user enters two keys: Anthropic plus one speech vendor. Test spend: well under 1 USD.

## What we need

Turkish with English words mid-sentence, at most ~1 wrong word in 10, words that appear while speaking, nothing lost offline or on errors, no audio kept afterwards, no backend of ours.

## Apple on-device (iOS 26)

- SpeechAnalyzer + SpeechTranscriber run fully on device; models are downloaded via AssetInventory and live outside the app. [V] (WWDC25 session 277)
- Live words exist: "volatile results" are fast rough guesses, later replaced by finalized results. [V]
- Locale list is only knowable at runtime (`supportedLocales`, `supportedLocale(equivalentTo:)`). Apple publishes no list and no device list. [V] (docs, DTS forum reply)
- Turkish in SpeechTranscriber: the launch list had about 10 languages without Turkish [U]; one August 2026 blog says 42 locales including Turkish [U]. **Must check on Eren's iPhone.**
- DictationTranscriber uses "the same models as system dictation" and supports contextual strings (word bias) and custom vocabulary. [V] It is the old dictation Eren does not trust. It probably covers Turkish, but that is [U].
- Behaviour with embedded English words: one locale per transcriber [V]; no reports found on mixed speech. Expect English brand words to be spelled the Turkish way. [U, my expectation]
- No independent Turkish accuracy numbers found.

## On-device open models

- **WhisperKit (Argmax)**: MIT; recommends `large-v3-v20240930_626MB` for multilingual accuracy; better real-time streaming and custom vocabulary are in the paid Pro SDK. [V] (README). Reported 0.46 s latency, not for Turkish or iPhone. [U] Whisper is not truly streaming, and large models cost battery and heat. [U]
- **whisper.cpp**: same Whisper models, no real streaming. [U]
- **Moonshine**: the streaming models are English-only on Hugging Face; Turkish speech-to-text is not confirmed. [U]
- **Parakeet TDT 0.6B v3**: 25 European languages; Turkish not confirmed and probably absent. [U]
- **Newer**: Nemotron-3.5 streaming multilingual (CoreML, 40 locales) and Qwen3-ASR (52 languages) have iPhone ports; Turkish quality is unknown. [U] Worth a later look, not first.

## Cloud streaming

Key safety: vendors say never ship a long-lived key in a mobile app; a server should mint short-lived tokens (Soniox temporary keys, ElevenLabs single-use tokens, OpenAI client secrets). [U] That warning is about one developer key shared by all users. Here each person enters their own key: Keychain, this device only, never synced or committed. The remaining risk is a lost or compromised phone, so each user sets a spend cap in the vendor console. The app can also trade the stored key for a short-lived token per session.

- **Soniox**: one model, Turkish plus mid-sentence switching, ~0.12 USD/hour. [U, vendor claim]
- **ElevenLabs Scribe v2**: best on all pairs in an independent May 2026 code-switching benchmark (Arabic, Persian, German with English; not Turkish). [U]
- **Deepgram**: Turkish only as a single language; its switching mode names ~10 languages without Turkish. [U]
- **Speechmatics**: no Turkish–English pack. **AssemblyAI** Universal-3.5 Pro streaming lists Turkish with switching, in preview. [U]

## Independent evidence

I found no independent Turkish–English code-switching benchmark. Turkish-only numbers are vendor-published and not comparable (ElevenLabs 3.1–3.8% FLEURS, Soniox 1.25% vs ElevenLabs 3.16%, Speechmatics 7.74%). [U] Our own test decides.

## Architecture options

- **(a) Cloud only**: best accuracy, but nothing shows offline and every network drop is a risk.
- **(b) On-device only**: works offline, but on today's evidence it misses the 1-in-10 bar on mixed speech.
- **(c) Hybrid (recommended)**: cloud partials online, an Apple draft offline, local audio as the safety net, and a Haiku repair pass.

How (c) works:
1. **Capture.** One mic feed goes both to the live engine and to an audio file on disk, written in ~10 s chunks, file-protected, excluded from backup. A crash loses at most one chunk.
2. **Online.** Audio streams to the cloud; rough words appear dim and turn bright when final. If the socket drops, recording continues and the gap is re-sent from the file on reconnect.
3. **Offline.** Apple shows draft words, calmly marked as a draft. If the device has no Apple Turkish, show the breathing bot and "I'm holding your voice". Back online, the saved audio gets a cloud pass and the clean text replaces the draft.
4. **Save, then delete.** Transcript saved locally (SwiftData) before parsing; audio deleted only after the final transcript is saved. Undelivered audio older than 7 days: ask, never delete silently.
5. **Haiku repair.** The existing parse call to `claude-haiku-5-5` (0.10/0.50 USD per million tokens [U], Anthropic model table cached 2026-11-03) also gets the low-confidence words and a personal glossary (Coffs, screen protector, friends' names). It may only fix spelling or wrong-language words, never meaning, numbers or times, and returns what it changed; the original is kept. Cost: a fraction of a cent per dump.
6. **Keys.** Anthropic plus one speech vendor: 2 keys.

## Test protocol (about 10 real sentences)

Ask Eren for 12 iPhone recordings of 5–15 s, each with his exact intended text (voice files never in the repo):
- 3 brain-dumps with English words ("sticker ve screen protector alacağım").
- 2 with names and places (Coffs, friends, course codes).
- 2 with numbers, dates, times ("pazartesi 16:00", "3 tane").
- 2 fast and run-on; 2 in a noisy café or street.
- 1 self-correction ("yok, salı değil çarşamba").

Stream each file at real-time pace to each candidate (Mac script or test build). Score:
- **WER** after normalizing (lowercase, no punctuation, "16:00" = "saat dört"). Pass: average 10% or less.
- **Meaning-breaking errors**: wrong time, date, number, name or brand; dropped or merged task; flipped negation. Pass: none on times/dates, at most 1 in total.
- **English-word accuracy**, and **live lag** (from a screen recording; partials within about 1 s).
- Score again after the Haiku repair.

Candidates: Soniox, ElevenLabs Scribe v2 Realtime, Apple tr-TR with contextual strings; Deepgram Nova-3 `tr` with keyterms as an optional fourth. About 3 minutes of audio per vendor costs cents. Accounts need Eren's OK first.

## Comparison table

| Option | Turkish | TR–EN switching | Live partials | USD / hour (live) | Direct from iOS with own key |
|---|---|---|---|---|---|
| Apple SpeechTranscriber | Unclear; check on device [U] | No, one locale [V] | Yes, volatile [V] | Free | No key needed |
| Apple DictationTranscriber | Likely [U] | No [V] | Yes [V] | Free | No key needed |
| WhisperKit large-v3(-turbo) | Yes (Whisper) [U] | Partly, by model nature [U] | Basic in OSS; Pro is paid [V] | Free / Pro license | No key needed |
| whisper.cpp | Yes [U] | Partly [U] | Weak [U] | Free | No key needed |
| Moonshine | Not confirmed [U] | n/a | Yes, English only [U] | Free | No key needed |
| Parakeet v3 | Probably no [U] | n/a | Yes [U] | Free | No key needed |
| Soniox real-time | Yes [U] | Yes, vendor claim [U] | Yes [U] | ~0.12 (pages say 0.12–0.18) [U] | Yes, WebSocket, temp keys [U] |
| ElevenLabs Scribe v2 Realtime | Yes, 90+ languages [U] | Best in a non-Turkish benchmark [U] | Yes, partial + committed [U] | 0.39 (one page says 0.22) [U] | Yes, single-use token [U] |
| Deepgram Nova-3 / Flux multi | Yes, as `tr` only [U] | No Turkish in multi [U] | Yes [U] | ~0.46–0.47 [U] | Yes, WebSocket [U] |
| OpenAI gpt-live-transcribe / gpt-transcribe | Likely [U] | Unknown | Yes, deltas [U] | ~1.02 live; 0.27 batch [U] | Yes, client secrets [U] |
| AssemblyAI Universal-3.5 Pro streaming | Yes, preview [U] | Yes [U] | Yes [U] | Not found | Yes, WebSocket [U] |
| Speechmatics | Yes [U] | No Turkish pack [U] | Yes [U] | Not found | Yes [U] |
| Google Chirp 3 | Yes, tr-TR [U] | Unknown | Streaming conflicting [U] | Not found | Awkward (gRPC, GCP auth) [U] |
| Azure Speech | Yes [U] | Language ID add-on [U] | Yes [U] | Price hidden [U] | SDK, region key [U] |
| Gladia Solaria | Likely [U] | 100+ languages claim [U] | Yes [U] | 0.68 EUR [U] | Yes [U] |
| Mistral Voxtral Realtime | Not in the 13 languages [U] | n/a | Yes [U] | 0.36 [U] | Yes [U] |

## Sources

- Apple SpeechTranscriber docs [V]: https://developer.apple.com/documentation/speech/speechtranscriber
- Apple DictationTranscriber docs [V]: https://developer.apple.com/documentation/speech/dictationtranscriber
- WWDC25 "Bring advanced speech-to-text to your app with SpeechAnalyzer" [V]: https://developer.apple.com/videos/play/wwdc2025/277/
- Apple forum on locales and devices: https://developer.apple.com/forums/thread/802863 , https://developer.apple.com/forums/thread/802969
- SpeechAnalyzer locale blog posts: https://blog.addpipe.com/apple-speechanalyzer-api/ , https://loronote.com/en/blog/apple-speechanalyzer-vs-whisper
- WhisperKit README [V]: https://github.com/argmaxinc/WhisperKit ; paper: https://arxiv.org/abs/2507.10860
- Moonshine: https://huggingface.co/moonshine-ai/moonshine-streaming-tiny , https://arxiv.org/abs/2602.12241
- Parakeet v3: https://huggingface.co/nvidia/parakeet-tdt-0.6b-v3
- Nemotron / Qwen3-ASR iOS ports: https://github.com/soniqo/speech-swift
- Deepgram: https://deepgram.com/learn/deepgram-expands-nova-3-with-italian-turkish-norwegian-and-indonesian-support , https://developers.deepgram.com/docs/multilingual-code-switching , https://deepgram.com/pricing
- Soniox: https://soniox.com/compare-stt/soniox-vs-elevenlabs/turkish , https://soniox.com/docs/guides/websocket-authentication
- ElevenLabs: https://elevenlabs.io/docs/eleven-api/guides/how-to/speech-to-text/realtime/client-side-streaming.md , https://elevenlabs.io/pricing/api , https://elevenlabs.io/speech-to-text/turkish
- OpenAI: https://developers.openai.com/api/docs/models/gpt-live-transcribe , https://developers.openai.com/api/docs/models/gpt-transcribe , https://developers.openai.com/api/reference/resources/realtime/subresources/client_secrets/methods/create
- AssemblyAI: https://assemblyai.com/docs/streaming/universal-streaming/multilingual-transcription , https://www.assemblyai.com/languages/turkish
- Speechmatics: https://docs.speechmatics.com/introduction/supported-languages , https://www.speechmatics.com/speech-to-text/turkish
- Google Chirp 3: https://docs.cloud.google.com/speech-to-text/docs/models/chirp-3
- Azure: https://azure.microsoft.com/pricing/details/speech/
- Gladia: https://www.gladia.io/pricing.md , https://www.gladia.io/product/audio-intelligence/code-switching
- Mistral Voxtral: https://mistral.ai/news/voxtral-transcribe-2
- Code-switching benchmark (Arabic, Persian, German; May 2026): https://arxiv.org/abs/2605.19069
- Claude Haiku model and price: Anthropic model table (claude-api reference bundled with Claude Code, cached 2026-11-03)
