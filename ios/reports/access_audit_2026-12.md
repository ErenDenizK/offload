# Access audit, 2026-12-10 (batch 5, step one)

Own simulator (iPhone, iOS 26), sample day "light", Turkish. Tool: `XCUIApplication.performAccessibilityAudit`
on home, overview, stage (typing), settings root, Ses ve dil, Veriler, Bot, Bildirimler and a pop
(`Batch5AuditUITests.testAuditScreens`), once at the standard text size and once at Accessibility XXXL.
Reduce Motion and Reduce Transparency read from the code (the simulator setting cannot be set per launch).

## Findings

| # | Where | What | How bad |
|---|---|---|---|
| A1 | Every screen | **Text size is ignored.** "Dynamic Type font sizes are unsupported" on 26 to 80 elements per screen; at XXXL the app looks and audits the same as standard (identical counts). The text roles are fixed sizes (D3) | High for low-vision users; needs the design pass named in "Not ready" |
| A2 | Every screen | **Contrast** below the audit's threshold on 24 (home) to 64 (Bildirimler) elements: the second and third tone text (fg2/fg3: area words, "6 gün", "1 sa boş", "+0", day-bar letters, settings notes and values) over the water ground | Medium; a palette question for the lead (the tones are designed dim), not a code fix |
| A3 | Overview strip | **Hit areas under 44 pt**: the "TESLİMLER" label (74 × 14 pt) and its count, and the parts of each strip card (title, area, hour, "5 gün") read as separate small targets | Medium: the card as a whole opens, but VoiceOver offers each piece |
| A4 | Pop band (a work) | "6 saat bitti", "bugün", "Cuma 17:00 teslim" each reported as a small target though none is a control | Low: they are not buttons; mark them as one static element. **2026-12-10:** combined into one element (A4 fix); the audit still reports the combined line (310 × 16 pt) as "hit area too small". It is plain text with no gesture and no button trait, and takes no tap: a false positive, left as it is |
| A5 | Every screen | One "Element has no description" the size of the whole screen (0,0,402,874): the light layer or a full-screen container reaches VoiceOver with no label | Medium: an empty stop for VoiceOver. **Fixed 2026-12-10:** it was the pop's tap-to-close scrim (always in the hierarchy at opacity p; its tap gesture made it an element). Hidden from accessibility; VoiceOver closes the pop with escape. Audit: 0 on home and overview |
| A6 | Stage (typing) | Three unnamed 134 × 44 pt elements side by side at y 546: the keyboard's suggestion bar or the stage's controls row | Low to medium; to check by hand with VoiceOver. **Traced 2026-12-10:** the system keyboard's suggestion bar (`SystemInputAssistantView` › `CenterPageView`, the three prediction slots, empty in the simulator). Not ours; nothing to change |
| A7 | Home | 9 small targets on the home (the strip label and the strip cards as in A3) | Medium, as A3 |
| A8 | Reduce Motion (code) | Read in: the light (still), the bot's pose (calm), the press (no squash), the first run (fades), the settings stack (fade). **Not read in**: the pop's growth and return, the bot's travel to the stage and back, the tour after a turn, the strip's slide, the day line's morph, the stage's menu rise | Medium: large movements remain with the setting on |
| A9 | Reduce Transparency | Built in this batch (5.2): the stage, settings, pop and sheets draw the opaque veil ground in place of the blurred home | Done |
| A10 | VoiceOver on the stage bot | Built in this batch (5.1): "Kapat", "Tamam", "Gönder"; hidden while it thinks | Done |

## Not covered

- A real VoiceOver walk by ear (order of elements, what each announces in sequence); the audit checks elements, not
  the reading order.
- The first run, the world picker and the day line's open form were not audited.
- Raw output: the test's attachments (`audit_<screen>`), not committed (simulator paths and frames only).
