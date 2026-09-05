# usage-rotate

Monthly rotation for token usage logs. Old logs get gzipped into an archive
directory, and the newest few archives per month are kept.

```sh
bin/usage-rotate --log-dir var/usage-logs
```
