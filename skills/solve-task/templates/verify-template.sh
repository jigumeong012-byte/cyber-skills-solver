#!/usr/bin/env bash
# =====================================================================
#  Self-grading script — <task name>
#  One marking item = one check. First argument = marking ID, verbatim.
#  Run on: <e.g. master node, as root>
#  Usage: bash verify.sh            (all items)
#        bash verify.sh 1-3        (only IDs starting with 1-3)
# =====================================================================
# No -e: one failing check must not stop the others.
set -u

# ----- Parameters (copied from the task sheet; edit only here) ------------------------
NS="web"
SVC="web-svc"
# ---------------------------------------------------------------------

TIMEOUT="${CHECK_TIMEOUT:-15}"   # max seconds per check
FILTER="${1:-}"                  # optional ID prefix filter
PASS=0
FAIL=0
FAILED_IDS=()

if [[ -t 1 ]]; then G=$'\e[32m'; R=$'\e[31m'; D=$'\e[2m'; N=$'\e[0m'; else G=""; R=""; D=""; N=""; fi

_skip() { [[ -n "$FILTER" && "$1" != "$FILTER"* ]]; }

_result() {  # _result <ok:0|1> <ID> <description> <output>
  if [[ $1 -eq 0 ]]; then
    PASS=$((PASS + 1))
    printf '%s[PASS]%s %-8s %s\n' "$G" "$N" "$2" "$3"
  else
    FAIL=$((FAIL + 1))
    FAILED_IDS+=("$2")
    printf '%s[FAIL]%s %-8s %s\n' "$R" "$N" "$2" "$3"
    [[ -n "$4" ]] && printf '%s%s%s\n' "$D" "$(tail -n 5 <<<"$4" | sed 's/^/           | /')" "$N"
  fi
}

# check <ID> <description> <command>
#   PASS when the command succeeds (exit 0)
check() {
  _skip "$1" && return 0
  local out rc
  out=$(timeout "$TIMEOUT" bash -c "$3" 2>&1); rc=$?
  _result "$rc" "$1" "$2" "$out"
}

# check_out <ID> <description> <command> <expected regex>
#   PASS when the output matches the regex (grep -E)
check_out() {
  _skip "$1" && return 0
  local out
  out=$(timeout "$TIMEOUT" bash -c "$3" 2>&1)
  if grep -Eq -- "$4" <<<"$out"; then
    _result 0 "$1" "$2" ""
  else
    _result 1 "$1" "$2 (expected: /$4/)" "$out"
  fi
}

# check_fail <ID> <description> <command>
#   PASS when the command FAILS (things that must be blocked or denied)
check_fail() {
  _skip "$1" && return 0
  local out rc
  out=$(timeout "$TIMEOUT" bash -c "$3" 2>&1); rc=$?
  if [[ $rc -ne 0 ]]; then
    _result 0 "$1" "$2" ""
  else
    _result 1 "$1" "$2 (should be blocked but succeeded)" "$out"
  fi
}

# =====================================================================
#  Checks — in marking-sheet order
# =====================================================================

# --- 1. <marking area> ----------------------------------------------
check     "1-1"  "$NS namespace exists" \
          "kubectl get ns '$NS'"
check_out "1-2"  "$SVC service port 80" \
          "kubectl -n '$NS' get svc '$SVC' -o jsonpath='{.spec.ports[*].port}'" \
          '(^| )80( |$)'
check_fail "1-3" "$SVC blocked from other namespaces" \
          "kubectl -n default exec tmp-client -- curl -s -m 3 http://$SVC.$NS.svc.cluster.local"

# =====================================================================
echo
echo "Result: PASS ${PASS} / FAIL ${FAIL} / total $((PASS + FAIL))"
if [[ $FAIL -gt 0 ]]; then
  echo "Failed: ${FAILED_IDS[*]}"
  exit 1
fi
