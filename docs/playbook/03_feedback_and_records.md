# 03 · The feedback loop and the records, in operating detail

The single most important system. Its purpose: nothing the owner says ends without a trace, and he can see that.

## The path of one message

```
his message ──► LEDGER (verbatim + item table) ──► for each item, one of:
                  decision_log §n      (a rule or choice was made)
                  a brief to an agent  (design or research work)
                  a builder task       (code; phone bugs go first)
                  POOL line            (open, held, waiting for him)
                  "no change"          (heard, nothing to do)
after work ──► ON_PHONE line ("since <commit>") ──► his next test ──► LEDGER …
```

## Ledger entry: the exact shape
- Heading: id, date, a five-word title.
- "Verbatim:" his text unchanged. Images saved next to it and described in two lines (what is drawn, what is written on it).
- A table: `# | What he said | Where it went`. One row per atomic point. Rows for likes and "works now" too: they stop you from breaking what he approved.
- Reversals name what they reverse.
- Unclear phrase: quoted, then "(kept as said; read as: …)".

Cost: about five minutes of lead time per long message. It replaced hours of rework.

## Words are not decisions
A long first message about taste is a design conversation. Record it verbatim and itemise it, but do not mint numbered decisions and rules from it (the Eatmap restart produced 23 decision sections and 21 rules from two hours of musing; he had to say "kararlarıma kesin şeyle bakma"). A decision needs either his explicit ruling or his verdict on something he has seen. Until then it is a "working position", marked as such.

## Decision log: the exact shape
- `## §n (date): title (ledger id)`, then bullets: the decision, one line of reason, what it replaces.
- Decisions made by the lead from his description say so: "decided by the lead; he can overrule after trying it".
- Numbered sections make decisions citable in briefs and code comments ("§58").

## Telling him: the report after work reaches his phone
1. One line: which build, when, how installed, the stamp he should see.
2. A table: his point → cause found → what it is now → where to look.
3. What is real, what is only stored, what is empty (for surfaces with placeholders).
4. The limit of the evidence (simulator, synthetic input, not measured on device).
5. At most one decision for him, with your own lean stated.

## What failed in practice and the correction
| Failure | Correction |
|---|---|
| Items routed to a study and never surfaced again | Every study has `NOTES.md` with "open" and a link in STATE under "open for his verdict" |
| His bug reports waited behind planned work | Phone first; the batch order puts his test items at the top |
| "On the phone" claimed for things with code but no evidence | The builder runs a self-check: each claim needs a test or a picture, else it is listed as "code only" |
| Same item tracked in three files with different states | One home per item; others point |
| Messages between sessions invisible to him | `SESSION_MESSAGES.md`: one or two lines per message, both directions |
| Page comments on published sketches did not reach the lead | Say so on every share: "write your view in chat" |

## Audits
- **Ledger audit** (cheap model): every item gets a status or LOST. Run it before big handovers and when he says something feels dropped. In Offload the first audit found dozens of items without a home; later ones found few.
- **Self-audit of the lead** on his request: what is open at once, token spend per agent, stale files. It produced the twelve working rules.
- **Builder self-check**: claims vs evidence; values without a source id.

## Cold start
`STATE.md` top section must let a new or compacted session act within one read: what the app is, what is on the phone, what is in work, what waits for him, the two open studies, the next step. Update it at the end of each working day and before any expected compaction. Everything else can be found from it.
