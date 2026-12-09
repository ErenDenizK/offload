// The owner's remote control for the deployed relay. Needs two environment variables in the terminal:
//   RELAY_URL           the relay's address, e.g. https://offload-relay.<your-subdomain>.workers.dev
//   RELAY_ADMIN_SECRET  the ADMIN_SECRET you set with `npx wrangler secret put ADMIN_SECRET`
// Commands (from relay/):
//   npm run admin -- issue [label]    a new token for one tester (shown once; send it privately). The label is
//                                     optional, yours to choose so you can tell tokens apart: "1", "2" will do
//   npm run admin -- tokens           every token: id, label, when issued, when revoked
//   npm run admin -- revoke <id>      that tester is refused from now on
//   npm run admin -- today            today's requests and dollars, in total and per tester
//   npm run admin -- stop             every request is refused at once with "spend limit"
//   npm run admin -- start            back on

const url = process.env.RELAY_URL?.replace(/\/$/, "");
const secret = process.env.RELAY_ADMIN_SECRET;
if (!url || !secret) {
  console.error("Set RELAY_URL and RELAY_ADMIN_SECRET first (see the top of scripts/admin.ts).");
  process.exit(1);
}

const [command, arg] = process.argv.slice(2);
const routes: Record<string, [string, string, unknown?]> = {
  issue: ["POST", "/admin/tokens", arg === undefined ? {} : { label: arg }],
  tokens: ["GET", "/admin/tokens"],
  revoke: ["POST", `/admin/tokens/${arg}/revoke`],
  today: ["GET", "/admin/today"],
  stop: ["POST", "/admin/stop"],
  start: ["POST", "/admin/start"],
};
const route = routes[command];
if (!route) {
  console.error("Commands: issue [label], tokens, revoke <id>, today, stop, start");
  process.exit(1);
}
const [method, path, body] = route;
const r = await fetch(url + path, {
  method,
  headers: { authorization: `Bearer ${secret}`, "content-type": "application/json" },
  body: body === undefined ? undefined : JSON.stringify(body),
});
console.log(r.status, JSON.stringify(await r.json(), null, 2));
process.exit(r.ok ? 0 : 1);
