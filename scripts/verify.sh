#!/usr/bin/env bash
# Runs each federation against Postgres and checks, in SQL, what Lingua Franca promises:
#   consistency  - every replica logs the same value at every tag
#   determinism  - a second run produces the same trace
#   replay       - running again over the existing log writes nothing new
# plus, per example, the timing claim it was written to show.
set -euo pipefail
cd "$(dirname "$0")/.."

q() { psql -At -v ON_ERROR_STOP=1 -v federation="$fed" "$@"; }
trace() { q <<< "SELECT md5(string_agg(format('%s|%s|%s|%s', logical_time, microstep, source, value), ',' ORDER BY logical_time, microstep, source)) FROM lf.events WHERE federation = :'federation'"; }
count() { q <<< "SELECT count(*) FROM lf.events WHERE federation = :'federation'"; }
reset() { q -q <<< "DELETE FROM lf.events WHERE federation = :'federation'"; }
ok() { echo "ok - $fed: $1"; }
fail() { echo "not ok - $fed: $1"; exit 1; }

# verify <federation> <binary> <replicas>
verify() {
  fed=$1
  reset
  "./bin/$2" > /dev/null
  n=$(count)
  [ "$n" -gt 0 ] || fail "the run logged nothing"
  r=$(q <<< "SELECT count(DISTINCT source) FROM lf.events WHERE federation = :'federation'")
  [ "$r" = "$3" ] || fail "$r of $3 replicas logged"
  [ -z "$(q -f src/check.sql)" ] || { psql -v federation="$fed" -f src/check.sql; fail "replicas disagree"; }
  first=$(trace)
  ok "consistent ($n events, replicas agree at every tag)"

  reset
  "./bin/$2" > /dev/null
  [ "$(trace)" = "$first" ] || fail "second run produced a different trace"
  ok "deterministic (second run reproduced the trace)"

  "./bin/$2" > /dev/null
  [ "$(count)" = "$n" ] && [ "$(trace)" = "$first" ] || fail "replay changed the log"
  ok "replay (re-running over the existing log wrote nothing new)"
}

# Bank: managers wait as long as it takes (maxwait forever), so they agree but answer late.
verify bank BankLog 2

# Power grid: managers wait at most 100 ms. Every balance is logged at least that long after
# its tag, and not much longer (SLACK_MS allows for a slow machine).
verify grid GridLog 2
late=$(q -v slack="${SLACK_MS:-400}" <<< "SELECT count(*) FROM lf.trace WHERE federation = :'federation' AND (lag_ns < 100e6 OR lag_ns > (100 + :slack) * 1e6)")
[ "$late" = 0 ] || fail "$late balances logged outside maxwait .. maxwait + slack"
ok "maxwait bound (every balance logged 100 ms to $((100 + ${SLACK_MS:-400})) ms after its tag)"

# CAL theorem: answers are delayed by the 30 ms unavailability bound in logical time, and no more.
verify bounded BoundedLog 2
off=$(q <<< "SELECT count(*) FROM lf.events WHERE federation = :'federation' AND logical_time % 100000000 <> 30000000")
[ "$off" = 0 ] || fail "$off answers not exactly 30 ms after their query"
ok "bounded unavailability (every query answered exactly 30 ms later in logical time)"

psql -c "SELECT federation, source, count(*) AS events, round(min(lag_ns) / 1e6, 1) AS min_lag_ms, round(max(lag_ns) / 1e6, 1) AS max_lag_ms FROM lf.trace WHERE federation IN ('bank', 'grid', 'bounded') GROUP BY federation, source ORDER BY federation, source"
