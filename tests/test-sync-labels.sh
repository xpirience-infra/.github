#!/usr/bin/env bash
# Tests scripts/sync-labels.sh with a fake gh that logs its calls.
# Usage: bash tests/test-sync-labels.sh   (from anywhere)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p "$TMP/bin"
LOG="$TMP/calls.log"

# Repos of the fake org.
cat > "$TMP/repos.json" <<'EOF'
[{"name":"app-one","isArchived":false},
 {"name":"app-two","isArchived":false},
 {"name":"lib-three","isArchived":false},
 {"name":"old-archived","isArchived":true}]
EOF
# Custom property "areas" per repo: app-one has two, lib-three none, app-two an empty list.
cat > "$TMP/props-ok.json" <<'EOF'
[{"repository_name":"app-one","properties":[{"property_name":"areas","value":["api","web"]}]},
 {"repository_name":"app-two","properties":[{"property_name":"areas","value":[]}]},
 {"repository_name":"lib-three","properties":[]},
 {"repository_name":"old-archived","properties":[{"property_name":"areas","value":["api"]}]}]
EOF
cat > "$TMP/props-bad.json" <<'EOF'
[{"repository_name":"app-one","properties":[{"property_name":"areas","value":["api"]}]},
 {"repository_name":"app-two","properties":[{"property_name":"areas","value":["mobile"]}]}]
EOF

cat > "$TMP/bin/gh" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$GH_FAKE_LOG"
case "$1 $2" in
  "repo list") cat "$GH_FAKE_REPOS" ;;
  "api orgs/xpirience-infra/properties/values") cat "$GH_FAKE_PROPS" ;;
esac
exit 0
EOF
chmod +x "$TMP/bin/gh"

run() {
  local props="$1"; shift
  : > "$LOG"
  GH_FAKE_LOG="$LOG" GH_FAKE_REPOS="$TMP/repos.json" GH_FAKE_PROPS="$TMP/$props" PATH="$TMP/bin:$PATH" \
    bash "$ROOT/scripts/sync-labels.sh" "$@" > "$TMP/out" 2>&1
  RC=$?
}
fails=0
check() { if eval "$2"; then :; else echo "FAIL: $1"; fails=$((fails + 1)); fi; }
creates() { grep '^label create' "$LOG" || true; }

run props-ok.json
check "exits 0" '[ "$RC" -eq 0 ]'
check "5 label create calls (2 areas, 3 decision)" '[ "$(creates | grep -c .)" -eq 5 ]'
check "decision in every active repo" '(for r in app-one app-two lib-three; do creates | grep -q "^label create decision .*-R xpirience-infra/$r" || exit 1; done)'
check "no decision in archived repo" '! creates | grep -q "decision.*old-archived"'
check "area:api in app-one" 'creates | grep -q "^label create area:api .*-R xpirience-infra/app-one"'
check "area:web in app-one" 'creates | grep -q "^label create area:web .*-R xpirience-infra/app-one"'
check "no portal or infra in app-one" '! creates | grep -Eq "area:(portal|infra)"'
check "repo with empty areas gets no area label" '! creates | grep -q "area:.*app-two"'
check "repo without the property gets no area label" '! creates | grep -q "area:.*lib-three"'
check "archived repo skipped" '! creates | grep -q old-archived'
check "all creates use --force" '! creates | grep -v -- "--force" | grep -q .'
check "never deletes a label" '! grep -q "^label delete" "$LOG"'
check "kaizen and e2e never touched" '! grep -Eq "kaizen|e2e" "$LOG"'

run props-ok.json --dry-run
check "--dry-run exits 0" '[ "$RC" -eq 0 ]'
check "--dry-run creates nothing" '[ -z "$(creates)" ]'
check "--dry-run prints the plan" 'grep -q "area:web.*app-one" "$TMP/out"'

run props-bad.json
check "unknown area fails" '[ "$RC" -ne 0 ]'
check "unknown area creates nothing, even in valid repos" '[ -z "$(creates)" ]'
check "unknown area is named in the error" 'grep -q "mobile" "$TMP/out"'

run props-ok.json --bogus
check "unknown option fails" '[ "$RC" -ne 0 ]'
check "unknown option creates nothing" '[ -z "$(creates)" ]'

if [ "$fails" -eq 0 ]; then echo OK; else exit 1; fi
