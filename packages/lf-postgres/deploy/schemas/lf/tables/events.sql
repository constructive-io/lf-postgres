-- Deploy: schemas/lf/tables/events
-- made with <3 @ constructive.io
-- requires: schemas/lf

-- One row per event an LF reactor saw. The primary key is the LF tag, not arrival
-- order, so a federate that restarts and replays the same tags writes nothing new.
CREATE TABLE lf.events (
  federation text NOT NULL,
  source text NOT NULL,
  logical_time bigint NOT NULL,
  microstep integer NOT NULL DEFAULT 0,
  port text NOT NULL,
  value bigint,
  payload jsonb,
  physical_time bigint,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (federation, source, port, logical_time, microstep)
);

CREATE INDEX events_tag_idx ON lf.events (federation, logical_time, microstep);
