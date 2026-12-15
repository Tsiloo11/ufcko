#!/bin/sh
set -fu

IMAGE="${1:-fight-sim:1.0}"
FAILED=0

check() {
  # Intentional word-splitting on $1 with globbing disabled (-f)
  # shellcheck disable=SC2086
  out=$(docker run --rm "$IMAGE" $1 2>/dev/null)
  if [ "$out" = "$2" ]; then
    echo "PASS: '$1' -> $out"
  else
    echo "FAIL: '$1' -> got '$out', expected '$2'"
    FAILED=1
  fi
}

check_fails() {
  # shellcheck disable=SC2086
  if docker run --rm "$IMAGE" $1 >/dev/null 2>&1; then
    echo "FAIL: '$1' should have failed but succeeded"
    FAILED=1
  else
    echo "PASS: '$1' failed with non-zero exit code as expected"
  fi
}

check "--test" "All 6 C unit tests passed successfully!"

check "95 50 1"  "Power: 95 | Chin: 50 | Round: 1 -> KO Chance: 96.1% (HIGH KO/TKO FINISH)"
check "75 75 1"  "Power: 75 | Chin: 75 | Round: 1 -> KO Chance: 50.0% (TKO LIKELY)"
check "60 72 1"  "Power: 60 | Chin: 72 | Round: 1 -> KO Chance: 29.8% (UPSET / CHIN HOLDS)"
check "100 10 1" "Power: 100 | Chin: 10 | Round: 1 -> KO Chance: 99.0% (HIGH KO/TKO FINISH)"
check "10 100 1" "Power: 10 | Chin: 100 | Round: 1 -> KO Chance: 1.0% (UPSET / CHIN HOLDS)"

check_fails "abc 70 3"
check_fails "NaN 70 3"
check_fails "inf 70 3"
check_fails "0x10 70 3"
check_fails "120 70 3"
check_fails "80 70 6"
check_fails "80 70 2.5"
check_fails "80 70"

if [ "$FAILED" -eq 0 ]; then
  echo "All tests passed!"
else
  echo "Some tests failed!"
fi

exit "$FAILED"