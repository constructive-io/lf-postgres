-- Tags at which the two account managers logged different balances.
-- Zero rows means the federation was consistent. Usage: psql -v federation=bank -f src/check.sql
SELECT logical_time, microstep,
       max(value) FILTER (WHERE source = 'a1') AS a1,
       max(value) FILTER (WHERE source = 'a2') AS a2
FROM lf.events
WHERE federation = :'federation' AND port = 'balance'
GROUP BY logical_time, microstep
HAVING count(DISTINCT value) > 1 OR count(DISTINCT source) < 2
ORDER BY logical_time, microstep;
