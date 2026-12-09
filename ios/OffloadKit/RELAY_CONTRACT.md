# Relay contract

The app's side of the relay that holds the owner's Anthropic key (study:
`docs/research/key_cost_speed_2026-12-09.md`, section 3 (b); route F1). The server does not exist yet.
This file is what it must do so the app works through it unchanged. The client side is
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

## What the relay must add

- `x-api-key`: the owner's key, from the relay's secret store. Never logged, never returned.
- `anthropic-version`: pass the app's value through (or pin it to a value the relay was tested with).
- Nothing else in the body. The relay forwards the body unchanged, so the prompt cache prefix stays the
  same bytes for every user (the shared warm cache is the relay's main cost saving).

## What the relay must refuse (before calling upstream)

| Check | Answer |
|---|---|
| Missing, unknown or revoked install token | 401, `authentication_error` |
| Any path or method other than the two above | 404, `not_found_error` |
| `model` not in the allowed list (`claude-sonnet-5-5`, `claude-haiku-5-5`) | 400, `invalid_request_error` |
| `max_tokens` above 4000 | 400, `invalid_request_error` |
| The hash of `system` plus `tools` not one of the published prompt versions | 400, `invalid_request_error` |
| Any other top-level field than the ones the app sends (`model`, `max_tokens`, `cache_control`, `tools`, `tool_choice`, `system`, `messages`, `output_config`, `stream`) | 400, `invalid_request_error` |
| The device's daily cap (requests or tokens) reached | 429, `rate_limit_error`, with `retry-after` in seconds until the cap resets |
| The global daily dollar breaker tripped | 402, `billing_error` |

Error bodies use the API's own shape, so the app reads them with the same code:
`{"type":"error","error":{"type":"<type>","message":"<plain text>"}}`.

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

| Relay or upstream answer | App failure | Policy |
|---|---|---|
| 401 or 403 | `keyRejected` | words held |
| 402, or 429 with `error.details.error_code` `enforced_spend_limit_reached` | `spendLimit` | words held |
| 429 with `retry-after` | `rateLimited(retryAfter:)` (retried once by itself only when 60 s or less) | words held |
| 529, or `overloaded_error` mid-stream | `overloaded` | words held |
| 504, or `timeout_error` | `timeout` | words held |
| 500 and above (502 when upstream cannot be reached) | `server(status:)` | words held |
| any other 4xx (the refusals above) | `badRequest(status:type:)` | words stay on the stage |
| an `error` event mid-stream | the same row as its `error.type` would get as a status | as that row |
| the stream ends before `message_stop`, or the connection drops | `offline` | words held |
| upstream 200 passed through | read exactly as a direct answer | |

Nothing of a failed or partial turn is ever applied: the app applies a turn once, at its end.

## What the relay stores

No bodies. Per request: a hash of the install token, the time, the status, the model and the token
counts. That is enough for the daily caps, the breaker and the owner's bill.
