#!/usr/bin/env bash
# Tests scripts/sync-labels.sh with a fake gh that logs its calls.
# Usage: bash tests/test-sync-labels.sh   (from anywhere)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
LOG="$TMP/calls.log"

cat > "$TMP/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_FAKE_LOG"
if [ "$1 $2" = "repo list" ]; then
  printf 'app-one\nold-archived\n' | while read -r name; do
    archived=false; [ "$name" = old-archived ] && archived=true
    printf '{"name":"%s","isArchived":%s}\n' "$name" "$archived"
  done | jq -s '.' | {
    # Honour --jq like the real gh does.
    jq_expr=""; prev=""
    for a in "$@"; do [ "$prev" = "--jq" ] && jq_expr="$a"; prev="$a"; done
    if [ -n "$jq_expr" ]; then jq -r "$jq_expr"; else cat; fi
  }
fi
exit 0
EOF
chmod +x "$TMP/bin/gh"

run() { : > "$LOG"; GH_FAKE_LOG="$LOG" PATH="$TMP/bin:$PATH" bash "$ROOT/scripts/sync-labels.sh" "$@" > "$TMP/out" 2>&1; RC=$?; }
fails=0
check() { if eval "$2"; then :; else echo "FAIL: $1"; fails=$((fails + 1)); fi; }

run
check "script exits 0" '[ "$RC" -eq 0 ]'
creates="$(grep '^label create' "$LOG" || true)"
check "4 label create calls" '[ "$(printf "%s\n" "$creates" | grep -c "^label create")" -eq 4 ]'
for l in area:api area:web area:portal area:infra; do
  check "$l created in app-one" 'printf "%s\n" "$creates" | grep -q "^label create $l .*-R xpirience-infra/app-one"'
done
check "all creates use --force" '! printf "%s\n" "$creates" | grep -v -- "--force" | grep -q .'
check "archived repo skipped" '! grep -q "old-archived" <<<"$creates"'
check "kaizen and e2e never touched" '! grep -Eq "kaizen|e2e" "$LOG"'
first="$creates"

run
check "second run makes the same calls" '[ "$(grep "^label create" "$LOG")" = "$first" ]'

run --dry-run
check "--dry-run creates nothing" '! grep -q "^label create" "$LOG"'
check "--dry-run prints the plan" 'grep -q "area:api" "$TMP/out"'

run --bogus
check "unknown option fails" '[ "$RC" -ne 0 ]'
check "unknown option creates nothing" '! grep -q "^label create" "$LOG"'

if [ "$fails" -eq 0 ]; then echo OK; else exit 1; fi
