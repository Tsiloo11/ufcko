#!/bin/sh
set -fu

BASE="${1:-http://localhost:8000}"
FAILED=0

check() {
  name="$1"
  path="$2"
  expected="$3"

  body=$(curl -s "$BASE$path")
  if echo "$body" | grep -qF "$expected"; then
    echo "PASS: $name"
  else
    echo "FAIL: $name -> got '$body', expected to contain '$expected'"
    FAILED=1
  fi
}

check "homepage loads" "/" "UFC Knockout Probability Simulator"
check "high KO finish" "/calculate?power=95&chin=50&round=1" "KO Chance: 96.1% (HIGH KO/TKO FINISH)"
check "even matchup" "/calculate?power=75&chin=75&round=1" "KO Chance: 50.0% (TKO LIKELY)"
check "invalid text rejected" "/calculate?power=abc&chin=70&round=3" '"ok": false'
check "out of range round rejected" "/calculate?power=80&chin=70&round=6" '"ok": false'
check "metrics endpoint works" "/metrics" "fight_sim_calculations_total"
check "health endpoint works" "/health" '"status": "ok"'

if [ "$FAILED" -eq 0 ]; then
  echo "All website tests passed!"
else
  echo "Some website tests failed!"
fi

exit "$FAILED"