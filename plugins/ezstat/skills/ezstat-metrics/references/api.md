# EzStat HTTP API notes

Base URL: `https://api.ezstat.dev`. Auth: `Authorization: Bearer YOUR_API_KEY`
(replace `YOUR_API_KEY` with your EzStat API key).
Full reference: https://ezstat.dev/docs?ref=claude-plugin and https://ezstat.dev/llms.txt?ref=claude-plugin

From Claude, prefer the EzStat MCP tools (see [mcp-tools.md](mcp-tools.md));
the plugin's MCP connection already carries the key from the plugin settings.

## v1 routes (preferred for new code)

| Method and path | Purpose | Body or query |
| --- | --- | --- |
| `POST /api/v1/stats/{name}/count` | Increment a counter | JSON `{"count": 1}`; optional `"timestamp"` (Unix seconds) and `"ikey"` |
| `POST /api/v1/stats/{name}/value` | Record a value | JSON `{"value": 142}`; optional `"timestamp"` and `"ikey"` |
| `GET /api/v1/stats` | List stats | none |
| `GET /api/v1/stats/{name}` | One stat with datapoints | `range=1h,6h,24h,7d,30d,90d,180d`, or ISO `from` / `to` |
| `PATCH /api/v1/stats/{name}` | Set a description (max 500 chars, `null` clears) | JSON `{"description": "..."}` |
| `GET /api/v1/health` | Health check | none |

v1 routes return real HTTP status codes: 200 with `{"status":"ok"}` when stored,
4xx or 5xx when not. v1 error bodies are `{error: string}`. There is no public
alerts API; do not call `/api/v1/alerts`.

## StatHat-compatible routes

Use these only for existing StatHat code; change the base URL and keep the fields.

```bash
# /ez: counter or value by stat name, key in the form body
curl -sS -X POST https://api.ezstat.dev/ez -H "X-EzStat-Strict: 1" \
  -d "ezkey=YOUR_API_KEY" -d "stat=orders" -d "count=1"

# /c (counter) and /v (value): stat in `key`, API key in `ukey`
curl -sS -X POST https://api.ezstat.dev/c -d "key=api_requests" -d "ukey=YOUR_API_KEY" -d "count=1"
curl -sS -X POST https://api.ezstat.dev/v -d "key=response_time" -d "ukey=YOUR_API_KEY" -d "value=142"
```

On `/ez`, a rejection arrives as HTTP 200 with the verdict in the body unless
you send `X-EzStat-Strict: 1`. Optional `t` (Unix seconds) and `ikey` make a
retry safe: send the same `t` and `ikey` on every attempt.

## Errors worth recognising

| Symptom | Cause | Fix |
| --- | --- | --- |
| 403 with `error code: 1010`, no JSON body | Blocked default User-Agent (`Python-urllib/*`, `libwww-perl/*`) | Set a custom User-Agent |
| `invalid timestamp: too far in the future` | Milliseconds sent, or a skewed clock | Send Unix seconds |
| `invalid timestamp: before 2000-01-01` | Unset or null timestamp sent as 0 | Omit `t` or fix the variable |
| `datapoint limit reached` | Plan's monthly allowance used; the write is rejected, not dropped | Wait for the daily reset or upgrade |
| Count sent to a value stat, or the reverse | One name, one kind | Use a new name or the right field |
