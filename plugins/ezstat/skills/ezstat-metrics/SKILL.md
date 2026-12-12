---
name: ezstat-metrics
description: Record and read app metrics with EzStat, a simple hosted metrics API. Use when the user wants to count an event (signups, orders, errors, deploys, agent runs), record a value (latency, queue depth, cost), see or chart how a number changes over time, ask a question about their stats, set a webhook or Slack threshold alert, or migrate StatHat or StatsD-style instrumentation. Works through the EzStat MCP tools that this plugin connects, or plain curl against api.ezstat.dev.
license: MIT
compatibility: Uses the EzStat MCP tools from the hosted server at https://mcp.ezstat.dev, which this plugin connects with the EzStat API key entered in the plugin settings (MCP works on every plan, within plan limits). The HTTP examples need network access to api.ezstat.dev and curl.
metadata:
  homepage: "https://ezstat.dev/?ref=claude-plugin"
  docs: "https://ezstat.dev/docs?ref=claude-plugin"
  mcp-endpoint: "https://mcp.ezstat.dev"
  mcp-registry-name: "dev.ezstat/ezstat-mcp-server"
---

# EzStat metrics

EzStat records a number with one HTTPS request. A stat is created the first
time you send it, and its chart renders automatically in the EzStat dashboard.
There are two kinds of stat, and a name keeps its kind forever:

- **counter**: send `count` (an increment, default 1). Signups, orders, errors, deploys.
- **value**: send `value` (a measurement). Latency in ms, queue depth, cost, temperature.

## 1. Use the EzStat MCP tools first

This plugin connects the hosted EzStat MCP server at `https://mcp.ezstat.dev`.
The server authenticates with the EzStat API key the user entered in the
plugin settings, so the MCP tools need no key handling on your side. Prefer
them for every read and write:

| Task | MCP tool |
| --- | --- |
| Record a counter increment or a value | `track_metric` |
| See which stats exist | `list_stats` |
| Latest value, series and summary for one stat | `read_stat` |
| Plain-English question across the stats | `ask_ezstat` |
| Create, list or delete a webhook alert | `create_alert`, `list_alerts`, `delete_alert` |

Arguments and tips are in [references/mcp-tools.md](references/mcp-tools.md).

If a tool result says "No EzStat API key on this request", the key is not
configured in the plugin settings. Ask the user to add their EzStat API key in
the plugin settings (they can create one at
https://ezstat.dev/?ref=claude-plugin; the Free plan needs no card). Do not search the machine for a key, and never print, commit or
put a key in a URL.

## 2. HTTP with curl (fallback and code examples)

Use HTTP only when the MCP tools are not available, or when the user wants
code that calls EzStat directly. The examples use the placeholder
`YOUR_API_KEY`; the user replaces it with their own key when they run the
command themselves. Full endpoint notes are in
[references/api.md](references/api.md).

### Record a metric

```bash
# counter: +1 signup
curl -sS -X POST "https://api.ezstat.dev/api/v1/stats/signups/count" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"count": 1}'

# value: one latency measurement in ms
curl -sS -X POST "https://api.ezstat.dev/api/v1/stats/api.latency_ms/value" \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"value": 142}'
```

A stored point answers HTTP 200 with `{"status":"ok"}`. Any 4xx or 5xx means
it did not land; read the message and fix the cause.

### Rules that prevent bad data

- **Stat names:** letters, numbers, `_`, `-` and `.`, up to 128 characters.
  Use dotted names for grouping, like `checkout.success` or `api.latency_ms`.
- **One name, one kind.** Never send `value` to a counter or `count` to a value stat.
- **Timestamps are Unix seconds**, never milliseconds. Omit them for "now".
  Accepted range: 2000-01-01 up to 5 minutes ahead of server time.
- **Retries:** a point is deduplicated only when you send the same explicit
  timestamp and the same `ikey` on every attempt. Without both, a retry after a
  timeout can count twice. A timeout means "unknown", not "failed".
- **User-Agent:** Python's stdlib `urllib` and Perl `libwww-perl` default
  User-Agents are blocked at the edge with a bare 403 (error code 1010). Set any
  other User-Agent, ideally naming the service (`my-app/1.0`). curl, requests,
  fetch, Go and Java defaults all work.
- **Plan limits:** at the monthly datapoint limit, new points are rejected, not
  dropped, with `{"status":"error","msg":"datapoint limit reached ..."}` on `/ez`
  (HTTP 200 by default, or 429 if you sent `X-EzStat-Strict: 1`). A new stat name
  past the plan's stat count is also refused. Nothing already stored is deleted.

### Read metrics

```bash
# list every stat in the account
curl -sS "https://api.ezstat.dev/api/v1/stats" -H "Authorization: Bearer YOUR_API_KEY"

# one stat with its datapoints for the last 7 days
curl -sS "https://api.ezstat.dev/api/v1/stats/signups?range=7d" \
  -H "Authorization: Bearer YOUR_API_KEY"
```

`range` accepts `1h`, `6h`, `24h`, `7d`, `30d`, `90d` or `180d`. Or use ISO
`from` and `to` instead (not both styles at once). Reads are clamped to the
plan's retention.

For a free-form question across stats ("what spiked yesterday?"), use the
`ask_ezstat` MCP tool. It answers from the account's real data.

## 3. Alerts

Threshold alerts deliver to a webhook or Slack and are available on the Indie
plan and above (not on Free). Create and manage them with the MCP tools
`create_alert`, `list_alerts` and `delete_alert` (MCP works on every plan, within plan limits), or in
the dashboard. There is no public alerts REST API.
Conditions: `above`, `below`, `pct_change`, `heartbeat`, `missing_data`,
`sustained`. The stat must already exist, and the webhook must be a public
HTTPS URL. Email delivery is coming soon, so don't promise it.

Good defaults:
- Error counter: `above` a threshold with a 60-minute cooldown.
- A job that should report regularly: `heartbeat` with `window_minutes` a bit
  longer than its interval and `threshold` 0.

## 4. Coming from StatHat or StatsD?

StatHat-style code keeps working by changing the base URL to
`https://api.ezstat.dev`: the `/ez`, `/c` and `/v` endpoints accept the same
fields. `/ez` error bodies are `{status, msg}`: a rejection is HTTP 200
`{"status":"error","msg":"..."}` unless you add `X-EzStat-Strict: 1` (429 when
the datapoint quota is exceeded). For new code, prefer the v1 routes above
(v1 errors use `{error: string}`). Migration guide: https://ezstat.dev/migrate/stathat?ref=claude-plugin

## 5. Instrumenting code

When adding EzStat calls to an app:
- Send from the server side, never from a browser bundle (the key is a secret).
- Keep the key in the app's own server-side secret settings; if the project has
  an `.env.example`, list the key there without a value.
- Fire and forget with a short timeout (2 to 5 seconds) so metrics can't slow
  or break the request path. Log failures; don't raise them to users.
- Name stats after the event, not the code path (`orders.paid`, not `handler3`).

## Plans (USD, monthly)

Free $0 (no card, 10 stats, 300,000 datapoints/month, 30-day retention, no
alerts). Indie $19, Pro $49, Scale $99 per month, each with 10,000 stats and
more datapoints and retention; Pro adds Smart Alerts. Details:
https://ezstat.dev/pricing?ref=claude-plugin
