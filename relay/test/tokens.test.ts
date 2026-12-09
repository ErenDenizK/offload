// (1) Install tokens: issued by the owner, refused when unknown or revoked, kept only as hashes.
import assert from "node:assert/strict";
import { test } from "node:test";
import { ADMIN, appBody, post, setup } from "./helpers.ts";

const admin = (method: string, body?: unknown, secret = ADMIN): RequestInit => ({
  method,
  headers: { authorization: `Bearer ${secret}`, "content-type": "application/json" },
  body: body === undefined ? undefined : JSON.stringify(body),
});

test("the owner issues a token through the admin route; it works, and only its hash is stored", async () => {
  const r = await setup();
  const res = await r.send("/admin/tokens", admin("POST", { label: "Ayşe" }));
  assert.equal(res.status, 200);
  const { token, id, label } = (await res.json()) as { token: string; id: string; label: string };
  assert.match(token, /^ofl_[A-Za-z0-9_-]{32}$/);
  assert.equal(label, "Ayşe");
  assert.match(id, /^[0-9a-f]{12}$/);
  assert.ok(![...r.store.map.keys(), JSON.stringify([...r.store.map.values()])].some((s) => s.includes(token)), "token stored in clear");

  assert.equal((await r.send("/v1/models/claude-sonnet-5-5", { headers: { "offload-install-token": token } })).status, 200);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
});

test("missing, unknown and revoked tokens get 401 authentication_error, and nothing goes upstream", async () => {
  const r = await setup();
  const token = await r.issue("Can");
  const [{ id }] = await r.ledger.tokens();
  assert.equal((await r.send(`/admin/tokens/${id}/revoke`, admin("POST"))).status, 200);
  for (const t of [null, "ofl_unknown", token]) {
    const res = await r.send("/v1/messages", post(t, appBody()));
    assert.equal(res.status, 401);
    assert.deepEqual(((await res.json()) as { error: { type: string } }).error.type, "authentication_error");
    const check = await r.send("/v1/models/claude-sonnet-5-5", { headers: t ? { "offload-install-token": t } : {} });
    assert.equal(check.status, 401);
  }
  assert.equal(r.calls.length, 0);
  assert.ok((await r.ledger.tokens())[0].revoked);
});

test("the admin routes need the admin secret, and do not exist without one", async () => {
  const r = await setup();
  assert.equal((await r.send("/admin/tokens", admin("GET", undefined, "wrong"))).status, 401);
  assert.equal((await r.send("/admin/tokens", { method: "GET" })).status, 401);
  // The install token is not an admin secret.
  const token = await r.issue();
  assert.equal((await r.send("/admin/tokens", admin("GET", undefined, token))).status, 401);
  const off = await setup({ env: { ADMIN_SECRET: undefined } });
  assert.equal((await off.send("/admin/tokens", admin("GET", undefined, ""))).status, 404);
});

test("the owner lists tokens, sees today's counts, and can stop and restart the relay", async () => {
  const r = await setup();
  const token = await r.issue("Deniz");
  await r.send("/v1/messages", post(token, appBody()));
  await r.settle();
  const list = (await (await r.send("/admin/tokens", admin("GET"))).json()) as { label: string }[];
  assert.deepEqual(list.map((t) => t.label), ["Deniz"]);
  const today = (await (await r.send("/admin/today", admin("GET"))).json()) as {
    day: string;
    total: { requests: number; usd: number };
    perToken: { label: string; requests: number }[];
  };
  assert.equal(today.day, "2026-12-09");
  assert.equal(today.total.requests, 1);
  assert.ok(today.total.usd > 0);
  assert.deepEqual(today.perToken.map((t) => [t.label, t.requests]), [["Deniz", 1]]);

  assert.equal((await r.send("/admin/stop", admin("POST"))).status, 200);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 402);
  assert.equal((await r.send("/admin/start", admin("POST"))).status, 200);
  assert.equal((await r.send("/v1/messages", post(token, appBody()))).status, 200);
});

test("a token needs no name: the label is optional, the owner's choice, and may be a number", async () => {
  const r = await setup();
  const issue = async (body?: unknown) => {
    const res = await r.send("/admin/tokens", admin("POST", body));
    assert.equal(res.status, 200, JSON.stringify(body));
    return (await res.json()) as { token: string; id: string; label?: string };
  };
  const none = await issue();
  const empty = await issue({});
  const blank = await issue({ label: "  " });
  const two = await issue({ label: 2 });
  for (const t of [none, empty, blank]) assert.ok(!("label" in t));
  assert.equal(two.label, "2");
  const list = await r.ledger.tokens();
  assert.deepEqual(list.map((t) => t.label).sort(), ["2", undefined, undefined, undefined]);
  assert.ok(!JSON.stringify([...r.store.map]).includes("name"), "no name field is stored");
  // A token without a label works like any other.
  assert.equal((await r.send("/v1/messages", post(none.token, appBody()))).status, 200);
  await r.settle();
  assert.deepEqual((await r.today()).perToken.map((t) => [t.id, t.requests]), [[none.id, 1]]);
  // Anything but text or a number is refused.
  assert.equal((await r.send("/admin/tokens", admin("POST", { label: { first: "A" } }))).status, 400);
});
