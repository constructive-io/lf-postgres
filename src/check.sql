-- Tags where the sources of a federation logged different values on a port, or one logged nothing.
WITH sources AS (
  SELECT port, count(DISTINCT source) AS n
  FROM lf.events
  WHERE federation = :'federation'
  GROUP BY port
)
SELECT e.port, e.logical_time, e.microstep,
       jsonb_object_agg(e.source, e.value ORDER BY e.source) AS logged
FROM lf.events e
JOIN sources s USING (port)
WHERE e.federation = :'federation'
GROUP BY e.port, e.logical_time, e.microstep, s.n
HAVING count(DISTINCT e.value) > 1 OR count(DISTINCT e.source) < s.n
ORDER BY e.logical_time, e.microstep;
