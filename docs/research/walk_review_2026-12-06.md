# The lead's read of the walk, 2026-12-06 (first pass: failures, speech states, settings; Turkish, light load)

Source: `ios/reports/walk_2026-12-06/` (simulator, fake data). Looked at by the lead on contact sheets: the eleven
failure lines, the five speech states, every settings page, the picker shot. Not yet looked at: the stage acts at
three loads, the gallery, English. Nothing here is a taste verdict; those stay his.

## Plain faults (no word from him needed; owner Mac unless said)
| # | Seen | Why it is a fault | Smallest fix |
|---|---|---|---|
| W1 | "No key", "key rejected" and "spend limit" say "Ayarlar'dan ekleyince / bakabilirsin" and offer only "Kapat" | settings has no visible entry (a long press on the bot); the line points to a place he cannot find | a second choice on these three lines that opens the key page ("Anahtarı aç"); "Kapat" stays |
| W2 | Speech refused: "Konuşma tanıma izni kapalı. Ayarlar'dan açabilir ya da yazabilirsin." as small grey text, nothing to tap | "Ayarlar" here is the phone's settings, not the app's; same word, two places; no way there | the phrase becomes a tap target that opens the app's page in the phone's settings; wording "Telefonun ayarlarından" (lead writes the tokens) |
| W3 | `tr_light_speech-micDenied` shows the plain home with no message | either the capture missed the state or a refused microphone shows nothing | Mac checks which; if nothing is shown, it gets the same line and target as W2 |
| W4 | `tr_light_picker` shows the plain home, no dots, no step button, no "Tamam" | either the capture missed the picker or its controls are not visible at rest | Mac checks which and re-shoots |
| W5 | The helper lines under "Yaz" (speech states) are small and low in contrast against the ground | they are the only explanation of why he cannot speak | same size and tone as the bot's line; lead confirms on the re-shoot |
| W6 | The keyboard's return key is system blue | the only blue on a warm dark app | tint the stage's field with the world's accent |
| W7 | Bildirimler: a switch and two faded example cards with buttons | nothing is behind it (known, `docs/SCREENS.md` C); the faded buttons look tappable | hide the row until reminders exist: waits for his yes (already asked for in S4) |
| W8 | Key page with no key: a field, "Kaydet", "Henüz anahtar yok." | a stranger does not know what a key is or where it comes from | waits for the release decision (own key or relay); no work now |

## What reads right
- Every failure line keeps the promise without blame ("Söylediğin bende; ... yerleştiririm"), one line each, and the
  three server states share one line. With held words now retried by the kit, the promise is true.
- "Bir daha dene" appears only where trying again can help (unclear, refusal, generic).
- Settings root: the footnote "Buraya bota basılı tutarak da gelebilirsin." teaches the shortcut where it is seen.
- "Verin" says in one sentence what leaves the phone.

## Open after this pass
- The stage acts at three loads, the gallery and English: second pass.
- W1 to W6 go to the Mac session as one brief after its suites; W2's and W1's wording by the lead.
