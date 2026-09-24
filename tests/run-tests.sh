#!/usr/bin/env bash
# regression tests for bin/usage-rotate

set -uo pipefail

ROOT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")/.." && pwd)
ROTATE="$ROOT_DIR/bin/usage-rotate"
TMP_ROOT=$(mktemp -d)
trap 'rm -rf "$TMP_ROOT"' EXIT

failures=0

pass() { printf 'ok   %s\n' "$1"; }
fail() { printf 'FAIL %s\n' "$1"; failures=$((failures + 1)); }

check_file() {
  local label="$1" path="$2"
  if [ -f "$path" ]; then pass "$label"; else fail "$label"; fi
}

check_missing() {
  local label="$1" path="$2"
  if [ ! -e "$path" ]; then pass "$label"; else fail "$label"; fi
}

check_eq() {
  local label="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then pass "$label"; else fail "$label (got $actual)"; fi
}

sandbox() {
  local dir="$1"
  mkdir -p "$dir/logs"
  printf '{"tokens":12}\n' >"$dir/logs/2024-01.jsonl"
  printf '{"tokens":30}\n' >"$dir/logs/2024-02.jsonl"
  printf '{"tokens":7}\n' >"$dir/logs/live.jsonl"
  touch -t 202401150900 "$dir/logs/2024-01.jsonl"
  touch -t 202402150900 "$dir/logs/2024-02.jsonl"
  printf '%s' "$dir"
}

# 1. dry run leaves the tree alone
box=$(sandbox "$TMP_ROOT/dry")
"$ROTATE" --log-dir "$box/logs" --dry-run >/dev/null 2>&1
check_eq "dry run exits zero" 0 "$?"
check_file "dry run keeps january log" "$box/logs/2024-01.jsonl"
check_missing "dry run writes no archive" "$box/logs/archive/2024-01__2024-01.jsonl.gz"

# 2. real run compresses and removes closed months
box=$(sandbox "$TMP_ROOT/real")
"$ROTATE" --log-dir "$box/logs" >/dev/null 2>&1
check_eq "rotation exits zero" 0 "$?"
check_file "january archive exists" "$box/logs/archive/2024-01__2024-01.jsonl.gz"
check_missing "january source removed" "$box/logs/2024-01.jsonl"
check_file "current month untouched" "$box/logs/live.jsonl"

# 3. retention keeps the newest archives per bucket
box="$TMP_ROOT/keep"
mkdir -p "$box/logs/archive"
i=1
while [ "$i" -le 5 ]; do
  printf 'old\n' >"$box/logs/archive/2024-03__old$i.jsonl.gz"
  touch -t "2024030${i}0900" "$box/logs/archive/2024-03__old$i.jsonl.gz"
  i=$((i + 1))
done
printf '{"tokens":3}\n' >"$box/logs/2024-03.jsonl"
touch -t 202403200900 "$box/logs/2024-03.jsonl"
"$ROTATE" --log-dir "$box/logs" --keep 2 >/dev/null 2>&1
count=$(ls -1 "$box/logs/archive/2024-03__"*.gz | wc -l | tr -d ' ')
check_eq "retention trims bucket" 2 "$count"

# 4. bad retention values are rejected
box=$(sandbox "$TMP_ROOT/bad")
"$ROTATE" --log-dir "$box/logs" --keep 0 >/dev/null 2>&1
check_eq "zero keep rejected" 1 "$?"
"$ROTATE" --log-dir "$box/logs" --keep nope >/dev/null 2>&1
check_eq "non numeric keep rejected" 1 "$?"

# 5. missing log dir is an error
"$ROTATE" --log-dir "$TMP_ROOT/nope" >/dev/null 2>&1
check_eq "missing log dir rejected" 1 "$?"

# 6. config_value reads the toml defaults
# shellcheck source=../lib/common.sh
. "$ROOT_DIR/lib/common.sh"
printf 'keep_archives = 4\n' >"$TMP_ROOT/sample.toml"
check_eq "config value parsed" 4 "$(config_value "$TMP_ROOT/sample.toml" keep_archives 3)"
check_eq "config fallback used" 9 "$(config_value "$TMP_ROOT/sample.toml" missing_key 9)"

if [ "$failures" -ne 0 ]; then
  printf '%d check(s) failed\n' "$failures"
  exit 1
fi
printf 'all checks passed\n'
