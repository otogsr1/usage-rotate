# shellcheck shell=bash
# shared helpers for usage-rotate

set -o pipefail

log_info() {
  printf '[usage-rotate] %s\n' "$*" >&2
}

die() {
  printf '[usage-rotate] error: %s\n' "$*" >&2
  exit 1
}

require_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"
}

# config_value FILE KEY [DEFAULT]
# reads a flat `key = "value"` line out of a small toml file
config_value() {
  local file="$1" key="$2" default="${3-}" line value
  if [ ! -f "$file" ]; then
    printf '%s' "$default"
    return 0
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    case "$line" in
      "$key"*=*)
        value=${line#*=}
        value=${value%%#*}
        value=${value#"${value%%[![:space:]]*}"}
        value=${value%"${value##*[![:space:]]}"}
        value=${value%\"}
        value=${value#\"}
        printf '%s' "$value"
        return 0
        ;;
    esac
  done <"$file"
  printf '%s' "$default"
}

# month_bucket FILE
# prints YYYY-MM derived from the file mtime
month_bucket() {
  local file="$1" stamp
  if stamp=$(date -r "$file" +%Y-%m 2>/dev/null); then
    printf '%s' "$stamp"
  else
    date +%Y-%m
  fi
}
