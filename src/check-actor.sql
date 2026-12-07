-- Physical connections tag each message on arrival, so the two managers never share a tag
-- and check.sql does not apply. Compare instead the n-th balance each manager logged.
-- Rows returned are the positions where their histories differ.
-- Usage: psql -v federation=bank-actor -f src/check-actor.sql
WITH seq AS (
  SELECT source, value,
         row_number() OVER (PARTITION BY source ORDER BY logical_time, microstep) AS n
  FROM lf.events
  WHERE federation = :'federation' AND port = 'balance'
)
SELECT n,
       max(value) FILTER (WHERE source = 'a1') AS a1,
       max(value) FILTER (WHERE source = 'a2') AS a2
FROM seq
GROUP BY n
HAVING count(DISTINCT value) > 1 OR count(*) < 2
ORDER BY n;
