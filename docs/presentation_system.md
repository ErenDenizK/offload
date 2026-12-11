# How things are presented to Eren

Status: the system (2026-11-29). Draft by the lead, rewritten after one
research pass. Applies to every study page, the review hub
(`sketches/review/`) and chat messages to him.

Why: long explanation tires him and he reviews by eye, in batches (he does not have ADHD; corrected 2026-12-11). Boxes of sentences make
him stop reading (dictation 21). He looks at many things side by side
and dictates (EYE.md). Nothing may be hidden, but the important must
come forward (dictation 19).

## Rules (each with its reason)

1. **Show, do not tell.** The live thing or a picture of it is the
   explanation. Reason: a picture is read in one glance; a paragraph is
   skipped (the F and layer-cake scans, NN/g).
2. **One glance per item:** picture first, a name, ONE line of at most
   eight words, chips. Reason: people scan the first words and the left
   edge; put the word that differs first.
3. **Colour means one thing, everywhere, and never alone.** Every chip
   carries its word as well as its colour. Reason: colour is fast only
   when it is consistent; colour without a word fails for anyone who
   misreads it (WCAG 1.4.1).
4. **Few colours, kept for meaning.** Green = look here first. Amber =
   a question for you. Blue = the lead decided. Grey = everything else.
   No red. Reason: when everything is coloured nothing stands out.
5. **At most three "önce buna bak" per page; everything else stays
   visible** in "benzeri" and "muhtemelen değil". Reason: fewer
   options make choosing easier, mostly when there is no prior
   preference (Iyengar and Lepper; later studies find the effect
   smaller but real in that case); hiding cost us Sıra (dictation 19).
6. **Detail on demand:** reasons, research and cost sit behind one
   small "neden" toggle, never on the face. The toggle is always
   visible and opens in place. Reason: progressive disclosure works only
   when the split is right and the way in is obvious (NN/g).
7. **One question per page,** one sentence, on its own amber card at
   the top; a page without a question says so in one line. Reason:
   each answer he must give costs attention; a question goes to him only
   if its answer changes what is built next (work_system "Review load").
8. **Clear chunks.** Sections with obvious edges, one heading each, the
   same order on every page. Reason: chunking with visible boundaries
   is the most repeated practitioner advice for ADHD readers.
9. **Two type sizes, two weights.** Reason: many sizes and weights
   fragment attention (and EYE.md says two sizes).
10. **No motion he did not start.** Nothing autoplays; anything that
    moves has a play button and can be stopped. Reason: unasked motion
    pulls the eye away from what he is judging.
11. **Page chrome is a flat neutral tool**, never the app's own look;
    test controls sit outside the thing judged. Reason: anything that
    looks designed is read as design (EYE.md).

## Components

| Component | What it is |
|---|---|
| Tier chip | Filled pill: green "önce buna bak", grey "benzeri: X", dim "muhtemelen değil". |
| Status chip | Pill with a leading sign: "✓ karar verildi" (light), "? sana soru" (amber), "● ben karar verdim" (blue), "◌ bekliyor" (grey outline). |
| One-line item | Picture or dot, name, one line (≤ 8 words), chips on the right. Wraps to two lines on a phone, never more. |
| Plus / minus dots | Two short phrases: a light dot for the strength, a hollow dot for the weakness. Never green/red. |
| "neden" toggle | Small text button under an item; opens the detail in place with a short height transition; can be closed mid-way. |
| Question card | Amber card, one sentence, the picture that explains it, and the link where he answers by looking. |
| Status dot | For progress lists: ● yapıldı, ◐ yolda, ◆ sana bağlı (amber), ○ başlanmadı. Always with its word. |
| Thumbnail-first card | Picture on top (small JPEG cropped from the study's own sheet), then name, line, chips, link. |

## Do / don't

| Do | Don't |
|---|---|
| A picture, then one line | "Neye bak / Mantık / Ne zaman" boxes on every item |
| The same chip colours on every page | A new colour scheme per study |
| Say which option the lead prefers, with a chip | Hide options the lead does not prefer |
| Put reasons behind "neden" | Paragraphs on the face of a card |
| One question, with why it matters | Several questions, or "ne düşünüyorsun" |
| Tiny diagram when a picture explains it | Explaining a layout in words |
| Plain words, no exclamation marks | Praise, guilt, red, streaks |

## Chat messages to him

- At most five short lines: **yaptım** (one line), **bak** (one link,
  one thing to look at), **soru** (one, with why), **dönüş** (when to
  come back, a time or "hazır olunca").
- Lists, not paragraphs. Links on their own line. Everything else is on
  the hub page; the message points there.
- When nothing waits for him, say so in one line.

## Sources

- NN/g, "F-Shaped Pattern of Reading on the Web: Misunderstood, But
  Still Relevant" (2017): https://www.nngroup.com/articles/f-shaped-pattern-reading-web-content/
- NN/g, "Progressive Disclosure": https://www.nngroup.com/articles/progressive-disclosure/
- W3C, Understanding SC 1.4.1 Use of Color: https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html
- Iyengar and Lepper (2000), "When choice is demotivating": https://faculty.washington.edu/jdb/345/345%20Articles/Iyengar%20&%20Lepper%20(2000).pdf
- On the replication debate: https://www.bps.org.uk/research-digest/less-always-more-testing-limits-choice-paradox
- Salesforce, design for neurodiversity (chunking, staged fields): https://www.salesforce.com/blog/design-for-neurodiversity-slds/
- University of St Andrews, "Designing for users with ADHD": https://digitalcommunications.wp.st-andrews.ac.uk/2025/02/12/designing-for-users-with-adhd/
- Intuit, "How my ADHD makes me a better designer": https://design.intuit.com/adhd-and-design/

Note: the ADHD-specific sources are practitioner advice, not studies;
the rules above lean on them only where they agree with the studies.
