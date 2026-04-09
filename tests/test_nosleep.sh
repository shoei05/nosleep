#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$REPO_ROOT/bin/nosleep"
TMP_DIR="$(mktemp -d)"
STATE_DIR="$TMP_DIR/state"
LOG_FILE="$TMP_DIR/pmset.log"
STATUS_FILE="$TMP_DIR/status.env"
FAKE_PMSET="$TMP_DIR/pmset"

cleanup() {
  rm -rf "$TMP_DIR"
}

trap cleanup EXIT

cat > "$STATUS_FILE" <<'EOF'
SLEEP_DISABLED=0
SLEEP=0
DISPLAYSLEEP=0
STANDBY=0
TCPKEEPALIVE=1
WOMP=1
EOF

cat > "$FAKE_PMSET" <<'EOF'
#!/usr/bin/env bash

set -euo pipefail

LOG_FILE="${LOG_FILE:?}"
STATUS_FILE="${STATUS_FILE:?}"

# shellcheck disable=SC1090
source "$STATUS_FILE"

write_status() {
  cat > "$STATUS_FILE" <<STATUS
SLEEP_DISABLED=$SLEEP_DISABLED
SLEEP=$SLEEP
DISPLAYSLEEP=$DISPLAYSLEEP
STANDBY=$STANDBY
TCPKEEPALIVE=$TCPKEEPALIVE
WOMP=$WOMP
STATUS
}

if [ "${1:-}" = "-g" ]; then
  cat <<STATUS
System-wide power settings:
 SleepDisabled		$SLEEP_DISABLED
Currently in use:
 standby              $STANDBY
 sleep                $SLEEP
 displaysleep         $DISPLAYSLEEP
 tcpkeepalive         $TCPKEEPALIVE
 womp                 $WOMP
STATUS
  exit 0
fi

if [ "${1:-}" = "-a" ]; then
  printf '%s\n' "$*" >> "$LOG_FILE"
  key="${2:-}"
  value="${3:-}"

  case "$key" in
    disablesleep) SLEEP_DISABLED="$value" ;;
    sleep) SLEEP="$value" ;;
    displaysleep) DISPLAYSLEEP="$value" ;;
    standby) STANDBY="$value" ;;
    tcpkeepalive) TCPKEEPALIVE="$value" ;;
    womp) WOMP="$value" ;;
    *)
      echo "unexpected pmset key: $key" >&2
      exit 1
      ;;
  esac

  write_status
  exit 0
fi

echo "unsupported fake pmset invocation: $*" >&2
exit 1
EOF

chmod 755 "$FAKE_PMSET"

run_nosleep() {
  env \
    LOG_FILE="$LOG_FILE" \
    STATUS_FILE="$STATUS_FILE" \
    NOSLEEP_STATE_DIR="$STATE_DIR" \
    NOSLEEP_PMSET_BIN="$FAKE_PMSET" \
    NOSLEEP_SUDO_MODE="direct" \
    "$SCRIPT" "$@"
}

assert_eq() {
  local expected="$1"
  local actual="$2"
  local message="$3"

  if [ "$expected" != "$actual" ]; then
    echo "FAIL: $message" >&2
    echo "expected: $expected" >&2
    echo "actual:   $actual" >&2
    exit 1
  fi
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  local message="$3"

  if [[ "$haystack" != *"$needle"* ]]; then
    echo "FAIL: $message" >&2
    echo "missing: $needle" >&2
    echo "haystack: $haystack" >&2
    exit 1
  fi
}

assert_file_missing() {
  local path="$1"
  local message="$2"

  if [ -e "$path" ]; then
    echo "FAIL: $message" >&2
    echo "file should be absent: $path" >&2
    exit 1
  fi
}

assert_file_present() {
  local path="$1"
  local message="$2"

  if [ ! -e "$path" ]; then
    echo "FAIL: $message" >&2
    echo "file should exist: $path" >&2
    exit 1
  fi
}

assert_eq "3600" "$(run_nosleep __parse-duration 1h)" "1h should parse to 3600 seconds"
assert_eq "5400" "$(run_nosleep __parse-duration 90m)" "90m should parse to 5400 seconds"
assert_eq "0" "$(run_nosleep __parse-duration forever)" "forever should disable the timer"

run_nosleep on 2 >/dev/null
assert_file_present "$STATE_DIR/timer.pid" "timer pid file should be created"
assert_file_present "$STATE_DIR/timer.deadline" "timer deadline file should be created"

sleep 3

assert_file_missing "$STATE_DIR/timer.pid" "timer pid file should be removed after auto-off"
assert_file_missing "$STATE_DIR/timer.deadline" "timer deadline file should be removed after auto-off"

status_contents="$(cat "$STATUS_FILE")"
assert_contains "$status_contents" "SLEEP_DISABLED=0" "auto-off should restore disablesleep to 0"

log_contents="$(cat "$LOG_FILE")"
assert_contains "$log_contents" "-a disablesleep 1" "enable flow should set disablesleep to 1"
assert_contains "$log_contents" "-a disablesleep 0" "auto-off should set disablesleep to 0"

run_nosleep on forever >/dev/null
assert_file_missing "$STATE_DIR/timer.pid" "forever mode should not create a timer pid file"
assert_file_missing "$STATE_DIR/timer.deadline" "forever mode should not create a timer deadline file"

echo "All tests passed."
