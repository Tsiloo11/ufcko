#!/bin/sh
set -fu

IMAGE="${1:-fight-sim:1.0}"
FAILED=0

check() {
  expected="$1"
  shift
  out=$(docker run --rm "$IMAGE" "$@" 2>/dev/null)
  rc=$?
  if [ "$rc" -eq 0 ] && [ "$out" = "$expected" ]; then
    echo "PASS: '$*' -> $out"
  else
    echo "FAIL: '$*' -> rc=$rc, got '$out', expected '$expected'"
    FAILED=1
  fi
}

check_fails() {
  docker run --rm "$IMAGE" "$@" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 1 ] || [ "$rc" -eq 2 ]; then
    echo "PASS: '$*' failed with exit code $rc as expected"
  else
    echo "FAIL: '$*' exited with unexpected code $rc (expected 1 or 2)"
    FAILED=1
  fi
}

check "All 7 C unit tests passed successfully!" --test

check "Power: 95 | Chin: 50 | Round: 1 -> KO Chance: 96.1% (HIGH KO/TKO FINISH)" 95 50 1
check "Power: 75 | Chin: 75 | Round: 1 -> KO Chance: 50.0% (TKO LIKELY)" 75 75 1
check "Power: 68 | Chin: 75 | Round: 1 -> KO Chance: 37.8% (DECISION / GRAPPLE HEAVY)" 68 75 1
check "Power: 60 | Chin: 72 | Round: 1 -> KO Chance: 29.8% (UPSET / CHIN HOLDS)" 60 72 1
check "Power: 100 | Chin: 10 | Round: 1 -> KO Chance: 99.0% (HIGH KO/TKO FINISH)" 100 10 1
check "Power: 10 | Chin: 100 | Round: 1 -> KO Chance: 1.0% (UPSET / CHIN HOLDS)" 10 100 1

check_fails abc 70 3
check_fails NaN 70 3
check_fails inf 70 3
check_fails 0x10 70 3
check_fails +0x10 70 3
check_fails " 85.5" 70 3
check_fails 120 70 3
check_fails 80 70 6
check_fails 80 70 2.5
check_fails 80 70

if [ "$FAILED" -eq 0 ]; then
  echo "All tests passed!"
else
  echo "Some tests failed!"
fi

exit "$FAILED"