# 07 · Building an AI feature inside an app (if the new app has one)

What Offload's agent taught, stripped of its content.

## The arc
1. **First build: a pipeline** (speech → an interpreter that returns a structured plan → code applies it). It behaved like a command executor: missed third items, duplicated things, answered "Duydum" to anything unusual. The owner: "50 yıllık Siri kullanmıyoruz."
2. **Independent review.** A critic with no stake in the first design reviewed the architecture from zero. Its verdict changed the plan more than any amount of prompt tuning.
3. **Rebuild: one agent with acting tools** on the model's native tool loop. The model converses and decides; tools do the work and hold the guarantees: validation against a simulated result before applying, date resolution where his own words win, idempotency keys, per-turn undo. Conversation memory inside a session.
4. **Scenario book.** About ninety situations with candidate answers; the owner marked the ones he wanted. Rules were then written from his marks, not from the lead's taste. He marked them faster when the choices were stored where he could click instead of copying text.
5. **Tested with the strong model first**, cheaper model planned for production only after the behaviour is right on the same scenarios.

## Rules that came out of it
- **Expectations before prompt rules.** A prompt rule without a scenario behind it is a guess.
- **The model decides; the code guarantees.** Anything that must never go wrong (data loss, wrong date, double add) is a tool-side check with a unit test, never an instruction.
- **Log every turn** as a replayable bundle: input, system prompt version, tool calls, outputs, timings, tokens. Add a replay command. Logs with personal content stay on the device.
- **Measure before tuning.** Calls took 26 s; the cause was a structured-output schema compiled per request, not the model. Without the schema: about 1 s. Latency per turn afterwards: 2–3 s.
- **Cost facts to track from day one:** tokens of the cached system prompt (ours grew to about 9 k), tokens per turn, turns per day. Show a meter in the developer page.
- **The key.** The user's own API key, entered in the app, stored in the Keychain, never in the repository, logs or messages. Ask for it at the moment it is needed, not in the middle of onboarding.
- **Memory about the user** is a list of facts he can see and delete; it is not a hidden profile.
- **The agent needs a body in the UI.** In Offload the bot shows what the agent is doing (listening, thinking, placing). Decide early what the interface shows for each agent state; "it understood but nothing moved" reads as failure.
- **Check current API documentation** for model names, parameters and features instead of relying on memory.

## What generalises to an app without an AI feature
The split between judgment and guarantee, the scenario book as a specification the owner marks, and the replayable log all apply to any complex behaviour (search, recommendations, sync).
