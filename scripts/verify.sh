#!/usr/bin/env bash
# Runs the timestamped bank against Postgres and checks, in SQL, what Lingua Franca promises:
#   1. consistency  - both account managers log the same balance at every tag
#   2. determinism  - a second run produces the same trace
#   3. replay       - running again over the existing log writes nothing new
set -euo pipefail
cd "$(dirname "$0")/.."

trace() { psql -Atc "SELECT md5(string_agg(format('%s|%s|%s|%s', logical_time, microstep, source, value), ',' ORDER BY logical_time, microstep, source)) FROM lf.events WHERE federation = 'bank'"; }
count() { psql -Atc "SELECT count(*) FROM lf.events WHERE federation = 'bank'"; }

make -s reset
make -s run > /dev/null
make -s check
first=$(trace); n=$(count)
echo "ok 1 - consistent: $n events, managers agree at every tag"

make -s reset
make -s run > /dev/null
[ "$(trace)" = "$first" ] || { echo "not ok 2 - second run produced a different trace"; exit 1; }
echo "ok 2 - deterministic: second run reproduced the trace"

make -s run > /dev/null
[ "$(count)" = "$n" ] && [ "$(trace)" = "$first" ] || { echo "not ok 3 - replay changed the log"; exit 1; }
echo "ok 3 - replay: re-running over the existing log wrote nothing new"

psql -c "SELECT source, count(*) AS events, round(max(lag_ns) / 1e6) AS max_lag_ms FROM lf.trace WHERE federation = 'bank' GROUP BY source ORDER BY source"
