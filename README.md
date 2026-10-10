# usage-rotate

Monthly rotation for token usage logs. Anything older than the current month is
gzipped into `archive/YYYY-MM__name.jsonl.gz`, and each month bucket keeps a
handful of archives.

```sh
bin/usage-rotate --log-dir var/usage-logs --keep 3
bin/usage-rotate --log-dir var/usage-logs --dry-run
```

Settings live in `config/usage-rotate.toml`. Tests run with
`bash tests/run-tests.sh`.
