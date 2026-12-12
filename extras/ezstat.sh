#!/usr/bin/env sh
# Minimal EzStat client. Needs curl and EZSTAT_API_KEY.
# Usage:
#   ezstat.sh count <stat> [n]     increment a counter (default 1)
#   ezstat.sh value <stat> <num>   record a value
#   ezstat.sh list                 list stats
#   ezstat.sh read <stat> [range]  read a stat (range: 1h 6h 24h 7d 30d 90d 180d; default 24h)
set -eu
API="${EZSTAT_BASE_URL:-https://api.ezstat.dev}"
: "${EZSTAT_API_KEY:?Set EZSTAT_API_KEY to your EzStat API key (https://ezstat.dev/?ref=claude-plugin)}"
UA="ezstat-skill/1.0"
cmd="${1:-}"
case "$cmd" in
  count)
    stat="${2:?stat name required}"; n="${3:-1}"
    curl -sS --fail-with-body -m 10 -A "$UA" -X POST "$API/api/v1/stats/$stat/count" \
      -H "Authorization: Bearer $EZSTAT_API_KEY" -H "Content-Type: application/json" \
      -d "{\"count\": $n}" ;;
  value)
    stat="${2:?stat name required}"; v="${3:?value required}"
    curl -sS --fail-with-body -m 10 -A "$UA" -X POST "$API/api/v1/stats/$stat/value" \
      -H "Authorization: Bearer $EZSTAT_API_KEY" -H "Content-Type: application/json" \
      -d "{\"value\": $v}" ;;
  list)
    curl -sS --fail-with-body -m 10 -A "$UA" "$API/api/v1/stats" \
      -H "Authorization: Bearer $EZSTAT_API_KEY" ;;
  read)
    stat="${2:?stat name required}"; range="${3:-24h}"
    curl -sS --fail-with-body -m 10 -A "$UA" "$API/api/v1/stats/$stat?range=$range" \
      -H "Authorization: Bearer $EZSTAT_API_KEY" ;;
  *)
    sed -n '2,7p' "$0"; exit 2 ;;
esac
echo
