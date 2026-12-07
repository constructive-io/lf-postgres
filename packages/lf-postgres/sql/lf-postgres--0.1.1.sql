\echo Use "CREATE EXTENSION lf-postgres" to load this file. \quit
CREATE SCHEMA lf;

CREATE TABLE lf.events (
  federation text NOT NULL,
  source text NOT NULL,
  logical_time bigint NOT NULL,
  microstep int NOT NULL DEFAULT 0,
  port text NOT NULL,
  value bigint,
  payload jsonb,
  physical_time bigint,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (federation, source, port, logical_time, microstep)
);

CREATE INDEX events_tag_idx ON lf.events (federation, logical_time, microstep);

CREATE FUNCTION lf.append(
  federation text,
  source text,
  port text,
  logical_time bigint,
  microstep int,
  value bigint,
  physical_time bigint DEFAULT NULL,
  payload jsonb DEFAULT NULL
) RETURNS boolean AS $EOFCODE$
  WITH ins AS (
    INSERT INTO lf.events (federation, source, port, logical_time, microstep, value, physical_time, payload)
    VALUES (federation, source, port, logical_time, microstep, value, physical_time, payload)
    ON CONFLICT DO NOTHING
    RETURNING 1
  )
  SELECT EXISTS (SELECT 1 FROM ins);
$EOFCODE$ LANGUAGE sql VOLATILE;

CREATE VIEW lf.trace AS SELECT
  federation,
  logical_time,
  microstep,
  source,
  port,
  value,
  payload,
  physical_time - logical_time AS lag_ns
FROM lf.events
ORDER BY
  federation,
  logical_time,
  microstep,
  source,
  port;