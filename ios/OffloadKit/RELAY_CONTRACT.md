# Relay contract

The app's side of the relay that holds the owner's Anthropic key (study:
`docs/research/key_cost_speed_2026-12-09.md`, section 3 (b); route F1). The server is `relay/` (a
Cloudflare Worker, not yet deployed; its owner's guide is `relay/README.md`). This file is what it must do so
the app works through it unchanged. The client side is
`Connection.relay(baseURL:)` in `Sources/OffloadKit/Agent.swift`; the default stays `.direct`.

## What the app sends

The same requests as direct, to the relay's base URL instead of `https://api.anthropic.com`:

| Path | Method | Body | Used for |
|---|---|---|---|
| `{base}/v1/messages` | POST | the Messages API request body, byte for byte what direct would send | every agent request |
| `{base}/v1/models/{model}` | GET | none | the "Sına" check of the install token |

Headers (names in lower case):

| Header | Value |
|---|---|
| `offload-install-token` | the opaque install token (per tester for now; later issued after App Attest) |
| `anthropic-version` | the API version the app was built for (today `2026-10-21`) |
| `content-type` | `application/json` |

The app never sends `x-api-key` or `authorization` to the relay, and has no key on the device.

When the app streams (stage 1 of the study, behind a flag), the body carries `"stream": true` and nothing else
changes.

### The cache warm-up (behind `AgentConfig.warmCache`, off by default)

When he starts listening, the app may send one more body to `{base}/v1/messages`: `Agent.warmBody`. It makes the
API write the tools and system prompt to the prompt cache and answer at once with no content
(`"content": []`, `"stop_reason": "max_tokens"`, a `usage` with the cache tokens and no output tokens). It is the
real request with exactly these differences, and the relay accepts `max_tokens: 0` in this shape only:

| Field | In the warm-up |
|---|---|
| `max_tokens` | `0` |
| `messages` | exactly `[{"role":"user","content":"warmup"}]` |
| `tool_choice` | exactly `{"type":"auto"}` |
| `output_config` | exactly `{"effort": "low" \| "medium" \| "high"}` (the same effort as the real requests) |
| `model`, `tools`, `system` | as in a real request: an allowed model, a published prompt hash |
| `cache_control` (top level), `stream`, anything else | absent |

The app sends at most one per four minutes per prompt version (and none within four minutes of a real request).
The relay forwards it byte for byte like any request, counts it as one request against the device's daily cap and
its cache write or read against the dollar caps, and answers refusals and failures in the same shapes. The app
shows nothing for a warm-up, whatever the answer.

## What the relay must add

- `x-api-key`: the owner's key, from the relay's secret store. Never logged, never returned.
- `anthropic-version`: pass the app's value through (or pin it to a value the relay was tested with). The
  relay in `relay/` pins it (`ANTHROPIC_VERSION`).
- Nothing else in the body. The relay forwards the body unchanged, so the prompt cache prefix stays the
  same bytes for every user (the shared warm cache is the relay's main cost saving).

## What the relay must refuse (before calling upstream)

| Check | Answer |
|---|---|
| Missing, unknown or revoked install token | 401, `authentication_error` |
| Any path or method other than the two above | 404, `not_found_error` |
| `model` not in the allowed list (`claude-sonnet-5-5`, `claude-haiku-5-5`) | 400, `invalid_request_error` |
| `max_tokens` above 4000, or not a whole number from 1 up | 400, `invalid_request_error` |
| `max_tokens` 0 in any body that is not exactly the cache warm-up above | 400, `invalid_request_error` |
| The hash of `system` plus `tools` not one of the published prompt versions (see "Prompt hash" below) | 400, `invalid_request_error` |
| Any other top-level field than the ones the app sends (`model`, `max_tokens`, `cache_control`, `tools`, `tool_choice`, `system`, `messages`, `output_config`, `stream`) | 400, `invalid_request_error` |
| A body over 512 KB (524,288 bytes), by its `content-length` or by the bytes received | 413, `request_too_large` |
| A body that is not a JSON object | 400, `invalid_request_error` |
| The device's daily cap (requests or dollars) reached | 429, `rate_limit_error`, with `retry-after` in seconds until the cap resets |
| The global daily dollar breaker tripped | 402, `billing_error` |

Error bodies use the API's own shape, so the app reads them with the same code:
`{"type":"error","error":{"type":"<type>","message":"<plain text>"}}`.

Checks run in this order: token present, body size, JSON, the fields and the prompt hash, then token known
and caps. Nothing refused here reaches upstream or is counted.

## Prompt hash

The relay accepts a request only when its prompt is one the app ships:

- `hash = SHA-256( canonical({"system": body.system, "tools": body.tools}) )`, written as 64 lower-case hex
  characters, where `canonical` is JSON with the keys of every object sorted, no spaces, and strings and
  numbers as JavaScript's `JSON.stringify` writes them. So the hash depends on the content, not on how the app
  formatted its JSON.
- The accepted hashes are the relay's `PROMPT_HASHES` setting. For each prompt version they are eight: Turkish
  and English (`AgentConfig.language`), each with `AgentConfig.reminders` off (the default; version suffix
  `+no-reminders`) and on, and each of those with `AgentConfig.memory` off (the default; no suffix) and on
  (suffix `+memory-...+memory-tools-...`: the memory section follows the system text, and `keep` and `forget`
  follow the tools). `relay/scripts/prompt-hash.ts` prints them, rebuilding `system` and `tools` from
  `Prompts/` as `Agent.system(_:reminders:memory:)` and `Agent.tools(reminders:memory:)` do.
- What he let the bot keep about him is never part of the hash: it travels in `messages` (the first turn's
  text of a conversation), like the name he gave the bot.
- A build that changes a prompt file or how those two functions build the prompt needs its hashes published on
  the relay before testers get it; the relay's tests fail until they are.

For the `GET /v1/models/{model}` check the relay may answer itself: 200 with `{}` when the token is
valid, 401 when it is not. It costs no tokens either way.

## Streaming pass-through

- With `"stream": true` the relay passes the upstream `text/event-stream` through as it arrives, chunk by
  chunk, without buffering or rewriting it. The app's stream parser is the same for direct and relay.
  Whether a given host forwards a streamed body unbuffered is not verified; test it before choosing one.
- The relay counts usage from the `message_start` (input and cache tokens) and `message_delta` (output
  tokens) events it sees, or from the `usage` of a whole JSON answer.
- An upstream `error` event mid-stream is passed through unchanged.
- If the upstream connection drops, the relay closes the stream without inventing a `message_stop`. The
  app treats a stream that ends before `message_stop` as a dropped connection.

## How answers map to what the app shows

Mapping is in `Agent.failure(status:headers:body:)`; the relay only has to pick the status and type.

An upstream 401 or 403 means the owner's key was refused, which a tester cannot fix: the relay answers it as
502 `api_error` (the real status stays in the relay's log), so `keyRejected` through the relay always means
the install token.

| Relay or upstream answer | App failure | Policy |
|---|---|---|
| 401 from the relay (install token missing, unknown or revoked) | `keyRejected` | words held |
| upstream 401 or 403 (the owner's key), answered by the relay as 502 `api_error` | `server(status: 502)` | words held |
| 402, or 429 with `error.details.error_code` `enforced_spend_limit_reached` | `spendLimit` | words held |
| 429 with `retry-after` | `rateLimited(retryAfter:)` (retried once by itself only when 60 s or less) | words held |
| 529, or `overloaded_error` mid-stream | `overloaded` | words held |
| 504, or `timeout_error` | `timeout` | words held |
| 500 and above (502 when upstream cannot be reached or refuses the owner's key) | `server(status:)` | words held |
| any other 4xx (the refusals above) | `badRequest(status:type:)` | words stay on the stage |
| an `error` event mid-stream | the same row as its `error.type` would get as a status | as that row |
| the stream ends before `message_stop`, or the connection drops | `offline` | words held |
| upstream 200 passed through | read exactly as a direct answer | |

Nothing of a failed or partial turn is ever applied: the app applies a turn once, at its end.

## What the relay stores

No bodies. Per request: a hash of the install token, the time, the status, the model and the token
counts. That is enough for the daily caps, the breaker and the owner's bill.

Per install token: its hash, when it was issued or revoked, and an optional label the owner chooses to tell
tokens apart (a number is enough). The relay needs no tester's name.
