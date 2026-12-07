-- Deploy: schemas/lf/procedures/append
-- made with <3 @ constructive.io
-- requires: schemas/lf/tables/events

-- Returns true when the event is new, false when the same tag was already logged.
CREATE FUNCTION lf.append(
  federation text,
  source text,
  port text,
  logical_time bigint,
  microstep integer,
  value bigint,
  physical_time bigint DEFAULT NULL,
  payload jsonb DEFAULT NULL
) RETURNS boolean AS $$
  WITH ins AS (
    INSERT INTO lf.events (federation, source, port, logical_time, microstep, value, physical_time, payload)
    VALUES (federation, source, port, logical_time, microstep, value, physical_time, payload)
    ON CONFLICT DO NOTHING
    RETURNING 1
  )
  SELECT EXISTS (SELECT 1 FROM ins);
$$ LANGUAGE sql VOLATILE;
