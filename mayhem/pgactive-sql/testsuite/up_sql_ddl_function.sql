CREATE FUNCTION test_fn(IN inpar character varying (20), INOUT inoutpar integer, OUT timestamp with time zone) RETURNS SETOF record AS
$$
BEGIN
	PERFORM E'\t\r\n\b\f';

END;

$$ LANGUAGE plpgsql IMMUTABLE  STRICT;

ALTER FUNCTION test_fn(varchar, integer) SECURITY DEFINER CALLED ON NULL INPUT VOLATILE ROWS 1 COST 1;

CREATE OR REPLACE FUNCTION test_fn(IN inpar varchar, INOUT inoutpar integer, OUT timestamp with time zone) RETURNS SETOF record AS
$$
BEGIN
END;

$$ LANGUAGE plpgsql STABLE;

DROP FUNCTION test_fn(varchar, integer);

CREATE FUNCTION test_trigger_fn() RETURNS trigger AS
$$
BEGIN
END;

$$ LANGUAGE plpgsql;

CREATE FUNCTION showtrigstate(rel regclass)
RETURNS TABLE (
	tgname name,
	tgenabled "char",
	tgisinternal boolean)
LANGUAGE sql AS
$$
SELECT
  CASE WHEN t.tgname LIKE 'truncate_trigger%' THEN 'truncate_trigger' ELSE t.tgname END,
  t.tgenabled, t.tgisinternal
FROM pg_catalog.pg_trigger t
WHERE t.tgrelid = $1
ORDER BY t.tgname;

$$;

CREATE TABLE test_trigger_table (f1 integer, f2 text);

CREATE TRIGGER test_trigger_fn_trg1 BEFORE INSERT OR DELETE ON test_trigger_table FOR EACH STATEMENT WHEN (True) EXECUTE PROCEDURE test_trigger_fn();

CREATE TRIGGER test_trigger_fn_trg2 AFTER UPDATE OF f1 ON test_trigger_table FOR EACH ROW EXECUTE PROCEDURE test_trigger_fn();

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TRIGGER test_trigger_fn_trg1 ON test_trigger_table RENAME TO test_trigger_fn_trg;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table DISABLE TRIGGER test_trigger_fn_trg;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table DISABLE TRIGGER ALL;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table ENABLE TRIGGER test_trigger_fn_trg2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table ENABLE TRIGGER USER;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table ENABLE ALWAYS TRIGGER test_trigger_fn_trg;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

ALTER TABLE test_trigger_table ENABLE REPLICA TRIGGER test_trigger_fn_trg2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

DROP TRIGGER test_trigger_fn_trg2 ON test_trigger_table;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

SELECT * FROM showtrigstate('test_trigger_table'::regclass);

DROP FUNCTION test_trigger_fn();

DROP TABLE test_trigger_table;

DROP FUNCTION test_trigger_fn();

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP FUNCTION showtrigstate(regclass);