# Access checks for the security-tests workflow.
# Source this file, call expect_allowed / expect_denied, then finish_checks.

failures=0

# A denial counts only if the output matches the reason given for that check.
# Anything else (a typo, a missing resource, a denial from another layer) is an error.
run_check() {
  local expected=$1 name=$2 reason_pattern=$3 actual output reason="" result=PASS
  shift 3

  if output=$("$@" 2>&1); then
    actual=allowed
  elif [ -n "$reason_pattern" ] && reason=$(grep -m1 -oiE "$reason_pattern" <<<"$output"); then
    actual=denied
  else
    actual=error
    # Enough to diagnose the error, without subscription and object IDs.
    reason=$(head -n 3 <<<"$output" | sed -E 's/[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}/<id>/g')
  fi

  if [ "$actual" != "$expected" ]; then
    result=FAIL
    failures=$((failures + 1))
  fi

  # Only the matched part of a denial is printed: the logs are public.
  echo "$result | expected: $expected | actual: $actual | $name"
  if [ -n "$reason" ]; then
    echo "       $reason"
  fi
}

# expect_allowed <name> <command...>
expect_allowed() {
  local name=$1
  shift
  run_check allowed "$name" "" "$@"
}

# expect_denied <name> <reason regex> <command...>
expect_denied() { run_check denied "$@"; }

finish_checks() {
  if [ "$failures" -gt 0 ]; then
    echo "::error::$failures access check(s) failed."
    return 1
  fi
  echo "All access checks passed."
}
