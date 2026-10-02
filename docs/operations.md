# Operations

## What one run does

1. Globs `*.jsonl` inside the log directory.
2. Skips files whose mtime falls in the current month.
3. Gzips the rest to `archive/YYYY-MM__<name>.jsonl.gz`.
4. Trims every touched month bucket down to `keep_archives`.

## Cron entry

Run it early on the first day of the month, after the usage collector has
flushed its buffer:

```cron
15 1 1 * *  cd /srv/usage && bin/usage-rotate --log-dir var/usage-logs
```

## Dry runs

Rehearse a new log directory before pointing cron at it:

```sh
bin/usage-rotate --log-dir var/usage-logs --dry-run
```

The dry run prints the planned bucket for each file and touches nothing.

## Disk space

Archives are gzipped jsonl, so a month of token events usually shrinks by
roughly 8-12x. Keep `keep_archives` low on small volumes.

## Recovery

Archives are plain gzip streams, so `gzip -dc archive/2024-02__2024-02.jsonl.gz`
hands the original bytes back.
