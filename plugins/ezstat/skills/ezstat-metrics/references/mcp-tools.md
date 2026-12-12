# EzStat MCP tools

The EzStat MCP server exposes seven tools. MCP works on every plan, within plan limits.

- **Hosted (no install):** Streamable HTTP at `https://mcp.ezstat.dev`. This
  plugin connects it for you: it sends the EzStat API key you entered in the
  plugin settings (the `api_key` option, stored in secure storage) as
  `Authorization: Bearer <key>` on every request.

Registry name: `dev.ezstat/ezstat-mcp-server`. Source (MIT):
https://github.com/clira-dev/ezstat-mcp-server

| Tool | Use it to | Key arguments |
| --- | --- | --- |
| `track_metric` | Record a counter increment or a value | `stat` (required); `count` (integer, counters) or `value` (number, gauges); optional `timestamp` (Unix seconds). With neither `count` nor `value` it adds +1. |
| `list_stats` | See which stats exist and their type | optional `type`: `counter` or `value` |
| `read_stat` | Latest value, recent series, and a summary (count/min/max/avg/sum) for one stat | `name` (required); optional `from`, `to` (Unix seconds; default last 24 hours); optional `resolution`: `minute`, `hour`, `day` |
| `ask_ezstat` | Ask a plain-English question across the account's stats; the answer is grounded in the real data | `query` (required) |
| `create_alert` | Webhook alert on a stat (Indie plan and up) | `stat`, `condition_type` (`above`, `below`, `pct_change`, `heartbeat`, `missing_data`, `sustained`), `threshold` (use 0 for heartbeat/missing_data), `webhook_url` (public HTTPS); optional `window_minutes`, `cooldown_minutes` (default 60) |
| `list_alerts` | Show alerts: id, stat, condition, channel, enabled, last trigger | none |
| `delete_alert` | Remove an alert | `alert_id` from `list_alerts` |

## Workflow tips

1. Don't know the stat names? Call `list_stats` first.
2. Structured read of one stat: `read_stat`. Open question over many stats: `ask_ezstat`.
3. `create_alert` needs the stat to exist, so record at least one point first.
4. Alert deliveries retry with backoff and carry a stable `idempotency_key`, so a
   receiver can deduplicate.
5. A tool result with `isError: true` and "No EzStat API key on this request"
   means the key isn't configured. Ask the user to add it in the plugin
   settings; don't retry blindly and don't look for a key elsewhere.
