-- Verify: schemas/lf/tables/events


SELECT federation, source, logical_time, microstep, port, value, payload, physical_time, recorded_at FROM lf.events WHERE false;
