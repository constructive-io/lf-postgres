-- Revert: schemas/lf/procedures/append


DROP FUNCTION lf.append(text, text, text, bigint, integer, bigint, bigint, jsonb);
