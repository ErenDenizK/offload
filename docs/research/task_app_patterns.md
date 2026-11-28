# Task app patterns: mechanisms worth stealing

Research note for Offload, 2026-11-28. This covers mechanisms only, not looks. Most sources are vendor pages, store listings and review sites, and Reddit/HN threads could only be reached second-hand. Claims marked **Unverified** come from memory or a single anecdote.

## Mechanisms worth stealing

1. **Start date separate from due date** (Things 3): an item stays out of sight until its day comes, then shows up in Today. This solves *windowed items* and the *bounded home*.
2. **A soft "later today" section** inside Today (Things "This Evening"). This solves the *bounded home*: it splits now and later without a timeline.
3. **A capacity line** (Sunsama workload warning): the day tells you when it is full. This solves *overflow* honestly, without red.
4. **A swipe-through decision deck for leftovers** (Structured Replan: done, delete, reschedule, back to inbox). This solves the *overdue pile* and gives the *bot a job*.
5. **A review card before commit** for voice capture (Todoist Ramble: select or discard, plus spoken fixes like "Actually, I meant…"). This solves *voice correction*.
6. **Live interpretation while you speak or type** (Fantastical's parse preview). This solves *trust in parsing*.
7. **Pause without penalty** (Finch Pause mode, Todoist vacation mode). This solves *no guilt*.
8. **An honest "won't do" exit** (TickTick, per user report; Things "cancelled" into the Logbook). This solves the *"postponing for weeks"* item and keeps the *done-history clean*.

## 1. Bounded home

- **Things 3, Today plus This Evening.** Today should hold only what you'll do today, with calendar events on top and This Evening at the bottom. It works because the list is short by design, and the evening split gives a second bucket without clock times.
- **Sunsama, workload threshold.** It adds up planned times and warns you when the total goes over your limit. Reviewers call this the killer feature. Overflow becomes a choice you make, not a surprise.
- **Llama Life, one task with a countdown,** plus total list time and an estimated finish time. Showing one item is calming. The finish-time estimate gives a sense of control without showing the whole list.
- **Where overflow goes.** In Things it stays in Anytime, Upcoming or Someday. In Sunsama it goes to a backlog. In Motion the app auto-archives it, and users hate that the app "presumes" what they need. Overflow should go somewhere named, and the user should agree to the move.

## 2. "Held safely"

- **Things' Someday.** Items there don't appear in Anytime or Upcoming at all. That is safe, but nothing ever brings them back, so they rot (**Unverified** as a common complaint).
- **Structured's Inbox.** You capture now and sort later, and Replan can send things back there. It works because the inbox is one place you know.
- **Notion Calendar's all-day row.** Deadlines sit at the top as all-day items that take up no time. You see they exist without them taking over the day.
- **What causes anxiety:** red badges and overdue counts. Founders describe waking to "a wall of red" and then stopping opening the app. The lesson is to show that hidden items exist (a quiet count or a stack), never how late they are.

## 3. Loose and windowed items

- **Start date versus due date** (Things). A "next 2 days" item can have a start date of today and a soft end. Upcoming items turn into Today items when their date comes.
- **Rollover by consent** (Sunsama). You choose automatic rollover or a prompt that asks which tasks to carry forward. If you skipped yesterday's shutdown, it asks you to review yesterday first. The prompt version stops a pile from building up silently.
- **One-tap reschedule of the whole overdue group** (Todoist). The Reschedule button sits at the top of the overdue section, and Postpone moves a task to next week. This works, but the "overdue" label itself is the guilt.
- **Avoiding guilt:** newer apps (Smarter Day, Cuppalist) promise "no red overdue labels." For an item you have postponed for weeks, the healthy exits are Replan's swipe decision and an explicit "won't do."

## 4. Fixed events plus loose tasks in one view

- **Structured and Tiimo** put events, to-dos and routines on one timeline in soothing colours. They look good on a full day. On an empty day the timeline is mostly blank (**Unverified**).
- **Sorted³** "hyper-schedules" tasks and events on one timeline. Auto Schedule shows how much you can really get done in a day.
- **Things 3** lists the day's calendar events as a short block above the Today list, not as a grid. This scales down well to one or two items.
- **Takeaway:** the timeline should be an *option* that appears when the day has fixed times. A short event strip plus cards handles both the empty day and the packed one.

## 5. Big work split across days

- **Motion and Reclaim** auto-reschedule when a meeting runs over. Users say "nothing gets dropped" and that it lowers decision fatigue.
- **The complaints:** the plan feels "rigid" or "more oppressive than helpful," priorities don't match what the user expects, and it takes "hours, maybe weeks" to learn. Reclaim sometimes puts habits at odd times.
- **Akiflow** deliberately does not auto-schedule: you place every block yourself. That builds trust but costs effort.
- **Takeaway:** propose a plan, show what moved, and ask "OK?". That matches Offload's existing plan. Never move items silently.

## 6. Voice and natural-language capture

- **Todoist Ramble:** you talk, suggestions build up live, and you review, select or discard them. You can fix things by voice ("Actually, I meant…", "Remove that") and finish with "that's all" or a checkmark. One user reports that it missed "by 2pm" and some jargon.
- **Fantastical:** it shows what it thinks you mean *before* you commit. This is still the best pattern for trust.
- **Superlist and Saner.ai** turn voice into tasks with suggested deadlines. Saner users report confusing multi-step actions and crashes.
- **Complaints:** Voicenotes users report invented to-dos, cut-off transcripts and lost notes. AudioPen users dislike rewritten output with no raw transcript. Keep the raw words one tap away, and never lose a recording.

## 7. Completion

- **Llama Life** shows confetti on every task. Users love it, but it is the childish end of the scale.
- **Todoist** lets you turn goal celebrations and Karma off. Its "pop" sound is praised (anecdote on the Sunsama roadmap). Sunsama users ask for completion to "feel more satisfying," so there is demand for it.
- **Where done items go:** the Things Logbook keeps completed and cancelled items. Things 3.23 (Aug 2026) lets repeating to-dos be finished early. A quiet archive with a "cancelled" state fits Offload's "done never vanishes" rule.

## 8. Rituals

- **Sunsama's guided plan and shutdown** takes 10–15 minutes. People who keep it up love it. Second-hand Reddit reports say people quit because "the ritual felt like a chore rather than a relief," and it breaks down if you skip a morning. Sunsama merged its evening shutdown and planning into one flow.
- **Akiflow** has daily and weekly plan and shutdown rituals. A critic says you must review daily "so it doesn't fall behind."
- **Structured** has opt-in morning planning and overdue prompts.
- **Takeaway:** a ritual should take under a minute and be skippable, and skipping should have no cost. The bot can do the sorting, and the user just confirms.

## 9. Companion presence

- **Finch:** the pet grows when you act, and nothing punishes you when you don't. Pause mode protects your progress. It wears thin when gems, events and friend streaks pile up; one reviewer calls them "clutter and mental load."
- **Duolingo:** guilt notifications drive return visits, but users compare them to texts from a "clingy ex," and research suggests shame triggers defensiveness.
- **Grok Bot:** state is shown through motion (idle, working, waiting, done) with no separate status indicators.
- **Tolan:** warm and well liked, but chat-centred. Recent reviews complain mostly about price and bugs.
- **Rule:** the character stays charming when it reacts to *your* actions and costs no time. It turns into noise when it starts asking for attention.

## Known failure patterns

- **Red overdue labels and backlogs** lead to avoidance and then abandonment (Indie Hackers, Blind, Five Finds).
- **Capture buried under projects, tags and priorities** (Product Hunt discussion).
- **Rituals that become homework,** and skipping one breaks the system (Saner blog, citing Reddit).
- **Auto-plans that feel rigid or oppressive,** or that archive things without asking (Motion reviews).
- **Lost or invented voice items** (Voicenotes reviews).
- **Price for what is basically one feature** (Sunsama, Akiflow, Tolan).
- **Overwhelm from the tasks themselves, then app-hopping** (cavelab).
- **Note:** an iOS app called "Offload: Brain Dump & Tasks" already exists on the App Store, so the name collides.

## Sources

- Things lists: https://culturedcode.com/things/support/articles/2803579/ ; https://www.macstories.net/?p=48965 ; Logbook https://culturedcode.com/things/support/articles/4001304/ ; 3.23 https://macrumors.com/2026/08/19/things-3-23-brings-long-requested-overhaul-of-repeating-to-dos
- Sunsama: https://help.sunsama.com/docs/evening-daily-planning ; https://roadmap.sunsama.com/changelog/daily-shutdown ; https://www.asianefficiency.com/schedule-management/sunsama-review/ ; https://roadmap.sunsama.com/improvements/p/completing-a-task-should-feel-more-satisfying ; https://roadmap.sunsama.com/improvements/p/not-doing-option
- Structured Replan: https://help.structured.app/en/articles/4511874 ; https://feedback.structured.app/changelog/structured-42-replan
- Todoist: https://www.todoist.com/help/articles/plan-your-day-with-the-today-view-UVUXaiSs ; https://todoist.com/help/articles/introduction-to-karma ; Ramble https://www.todoist.com/help/articles/dictate-and-add-tasks-with-ramble-P1Raq7vVF ; https://www.producthunt.com/p/todoist/ramble-by-todoist ; https://techcrunch.com/2026/01/21/todoists-app-now-lets-you-add-tasks-to-your-to-do-list-by-speaking-to-its-ai/
- Motion: https://www.capterra.com/p/214264/Motion/reviews/?rating=2 ; https://www.g2.com/products/motionapp ; https://blog.saner.ai/sunsama-vs-motion
- Reclaim: https://reclaim.ai/blog/habits-vs-tasks ; https://www.g2.com/products/reclaim-ai
- Akiflow: https://www.usecarly.com/blog/akiflow-review/ ; https://blog.saner.ai/akiflow-reviews
- Tiimo: https://apps.apple.com/app/tiimo/id1480220328 ; Sorted³: https://apps.apple.com/app/id1306893526 ; Smarter Day: https://apps.apple.com/app/id6736619323
- Notion Calendar: https://Notion.com/help/guides/getting-started-with-notion-calendar
- Fantastical: https://daringfireball.net/linked/2011/05/17/fantastical
- Llama Life: https://apps.apple.com/us/app/adhd-organizer-llama-life/id6454469750
- Apple Reminders iOS 26: https://support.apple.com/124025 ; https://9to5mac.com/2025/06/17/heres-everything-new-in-reminders-with-ios-26/
- Superlist: https://www.techradar.com/pro/superlist-review ; Saner: https://yespress.io/saner-ai ; Martin: https://apps.apple.com/app/id6453473083
- Voice apps: https://www.producthunt.com/products/voicenotes/reviews?page=2 ; https://www.notelyn.com/blog/audiopen-alternatives-reddit
- Finch: https://www.engadget.com/apps/this-self-care-virtual-pet-is-helping-me-get-my-act-together-160027169.html ; https://screensdesign.com/showcase/finch-self-care-pet
- Duolingo: https://businessinsider.nl/duolingo-is-mean-whiny-and-annoying-gen-z-loves-it/ ; https://thesun.my/going-viral/netizens-say-duolingo-notifications-feel-like-toxic-ex-texts
- Grok Bot: https://x.ai/news/designing-grok-bot ; Tolan: https://www.roborhythms.com/tolan-app-review/
- Failure patterns: https://www.indiehackers.com/post/i-stopped-opening-todo-apps-because-of-the-guilt-so-i-built-one-with-no-overdue-label-at-all-gEmxidjhiObz4OgDfPs4 ; https://www.teamblind.com/post/catching-up-with-overdue-tasks-tgwsdgnd ; https://buttondown.com/yury_mol/archive/why-youve-dropped-your-task-manager ; https://www.producthunt.com/discussions/84034-why-do-you-dislike-your-task-project-management-apps ; https://www.cavelab.dev/posts/task-manager-hopping/ ; https://hn.svelte.dev/item/44864134 ; Offload name: https://apps.apple.com/app/id6791619743
