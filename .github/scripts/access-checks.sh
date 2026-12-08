# Access checks for the security-tests workflow.
# Source this file, call expect_allowed / expect_denied, then finish_checks.

failures=0

# Only access control errors count as a denial; a typo or a missing resource must not pass as one.
denied_pattern='is forbidden: User|is forbidden: violates PodSecurity|AuthorizationFailed|do not have the required permissions|AADSTS700213'

run_check() {
  local expected=$1 name=$2 actual output reason="" result=PASS
  shift 2

  if output=$("$@" 2>&1); then
    actual=allowed
  elif reason=$(grep -m1 -E "$denied_pattern" <<<"$output"); then
    actual=denied
  else
    actual=error
    reason=$output
  fi

  if [ "$actual" != "$expected" ]; then
    result=FAIL
    failures=$((failures + 1))
  fi

  # Command output is never printed on success: the logs are public.
  echo "$result | expected: $expected | actual: $actual | $name"
  if [ -n "$reason" ]; then
    echo "       $reason"
  fi
}

expect_allowed() { run_check allowed "$@"; }
expect_denied() { run_check denied "$@"; }

finish_checks() {
  if [ "$failures" -gt 0 ]; then
    echo "::error::$failures access check(s) failed."
    return 1
  fi
  echo "All access checks passed."
}
