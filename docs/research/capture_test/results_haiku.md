# Capture test: Claude Haiku results

**Verdict: meets the V1 bar on this run, with one real failure (c22) and two soft ones. This is one run per case, not the three runs at temperature 0.3 that scoring.md asks for, so treat it as provisional.**

## Totals

- Pass 21, partial 2, fail 1.
- Lost things: 0 of 24. The bar needs 0.
- Cases that invent: 1 (c22). The bar allows at most 2.
- Dated operations: 13 of 13 right (100%). The bar needs 90%. c04 returned 2026-12-01, which is accepted.
- JSON valid: 24 of 24. Wrong kind: 0. Wrong measure or steps: 0.
- Average title score: about 1.9 of 2. Three titles scored 1 (c21, c24 twice).
- `say` hard failures: 0. Soft problems in c15, c24 and c19.
- Ask misuse: c22 (missing ask). c16 was correct.
- Groups: dates all clean. Kinds all clean. Existing things all clean. No-op clean. Ask 1 of 2.

| id | tests | result | reason |
|---|---|---|---|
| c01 | single thing | pass | Correct. |
| c02 | three things, no dates | pass | Three creates, none dated. |
| c03 | "pazara kadar" | pass | due 2026-11-29. |
| c04 | "haftaya salı" | pass | 2026-12-01, accepted. |
| c05 | stated hours | pass | 20 hours, due 12-04. |
| c06 | steps, no hours | pass | One thing, three steps, no hours invented. |
| c07 | appointment | pass | 11-30 16:00. |
| c08 | routine | pass | weekly:tue 10:00. |
| c09 | timed_thing | pass | 19:00 today. |
| c10 | complete two | pass | t1 and t2, t3 left alone. |
| c11 | progress | pass | 1 hour on p1. |
| c12 | move "not today" | pass | day null. |
| c13 | drop one of two similar | pass | s1 only. |
| c14 | self-correction | pass | Thursday 12-03 only. |
| c15 | venting, no ops | pass | No ops. Say is cold (see Patterns). |
| c16 | ambiguous target | pass | Ask, both choices. |
| c17 | vague "akşam" | pass | day only, no ask. |
| c18 | duplicate | pass | No create, says already held. |
| c19 | skip a routine day | pass | skip f1 on 12-01. |
| c20 | 80-word ramble | pass | All four things, dates and kinds right. |
| c21 | mis-heard brand | partial | "Telefon kılıfı al" drops iPhone. Not repaired. |
| c22 | request, not task | fail | Created "çalışma planı yap" instead of asking which final. Invented a thing. |
| c23 | "bir ara", no date | pass | No date, no ask. |
| c24 | two grouped things | partial | Titles drop which device (it went to note). Say invents a "Kadıköy listesi". |

## Patterns

1. **A request to the app is treated as a task.** c22. Only one case, but it is the exact trap the case was built for.
2. **Distinguishing detail lost from the title.** c21 (iPhone became "Telefon"), c24 (laptop and phone moved to note). The thing is held, but the title is vague.
3. **Say lines are generic or slightly off.** Most say "listeye eklendi". c15 says "Yapılacak bir şey söylenmedi", which reads like a report on a tired person. c24 names a list that does not exist. c19 says the class was cancelled, not that it was skipped once.
4. **Side note: group and place under-filled.** Group is missing in c01, c03 to c06, c17 and c20 (lab report and laundry). Place is missing in c02. Place carries the suffix in c09 ("Coffs'ta") and is a long phrase in c24.

## What to change

- **Pattern 1:** add a rule that a request to Offload itself (make a plan, remind me, explain) is not a task, and that a plan request asks which scope. Add a third example with two existing finals. This should fix it.
- **Pattern 2:** add a rule that the title keeps the word that tells similar things apart ("Laptop için sticker al"). Add an example that repairs "ayfon" to "iPhone". If c21 still fails after the example, that points to the model's world knowledge.
- **Pattern 3:** give say patterns for each op type. For venting, give a short acknowledgment ("Duydum.") and forbid describing what was not said. Say a skip is one day only.
- **Pattern 4:** list the group hints (Okul, Ev, Alışveriş) with trigger words. Say place is a bare name with no suffix.

Nothing here looks like a hard small-model limit. The two to watch on re-run are c22 (judging intent) and c21 (repair). If they still fail after the prompt changes, use a larger model for inputs with no existing match or a suspected mis-hearing.
