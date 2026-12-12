# Extras (not part of the Claude directory plugin)

`ezstat.sh` is a small shell helper for people who call the EzStat HTTP API from a
terminal. It is kept outside `plugins/ezstat`, so it is not shipped with the
plugin listed in the Claude directory.

It needs `curl` and your EzStat API key in the `EZSTAT_API_KEY` environment variable:

```bash
sh extras/ezstat.sh count signups 1
sh extras/ezstat.sh value api.latency_ms 142
sh extras/ezstat.sh list
sh extras/ezstat.sh read signups 7d
```
