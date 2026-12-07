-- Verify: schemas/lf/procedures/append


SELECT 'lf.append(text, text, text, bigint, integer, bigint, bigint, jsonb)'::regprocedure;
