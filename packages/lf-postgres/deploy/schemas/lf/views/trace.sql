-- Deploy: schemas/lf/views/trace
-- made with <3 @ constructive.io
-- requires: schemas/lf/tables/events

-- The federation's events in tag order, with the lag between logical and physical time.
CREATE VIEW lf.trace AS
SELECT federation, logical_time, microstep, source, port, value, payload,
       physical_time - logical_time AS lag_ns
FROM lf.events
ORDER BY federation, logical_time, microstep, source, port;
