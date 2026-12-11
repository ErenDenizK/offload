# Things said in order, app side (variant a), 2026-12-11

Simulator 4EB3200C, `-relations` (the developer switch "Sıralı şeyler (§93)" is off in every build), fake things,
canned turns. RelationsUITests: 9 of 9 green at this commit.

For the lead (asked 2026-12-11):
- `relations_lead_three_today.png`: laundry, market, food; touching corners 5 pt, 2 pt gap, outer corners as before.
- `relations_lead_closed_middle.png`: the market closed; laundry and food stay joined (closed things join nothing;
  the closed row stays where closed rows are).
- `relations_lead_straddle.png`: laundry at 18:00 is a today row; the market, picked for today, is a pick, drawn under
  the laundry in today's block; "Kitap iade" stays a plain pick.
- `relations_lead_behind_work.png`: the pinned work is left unjoined (handoff §3.6 fallback); "Hocaya gönder" shows its
  earlier-elsewhere corner (top leading at 5 pt).

Handoff §5 cases: `relations_today_joined`, `relations_waiting_joined`, `relations_first_closed`,
`relations_moved_tomorrow`, `relations_two_days`, `relations_off_stored_link`, `relations_later_timed`.

Notes:
- A thing given only a day by the bot becomes a pick (pickedFor), not a dated row; runs of such things all live in
  the picks block.
- A piece in a run is forced to a full-width piece, so a run stacks in a stack of 4 to 8 or 9 and more.
- Not done: the run-specific motions of handoff §3 (only the rows' existing springs); case 7 does not read the
  devlog request body (it checks that a turn's `after` with the flag off is not applied).
