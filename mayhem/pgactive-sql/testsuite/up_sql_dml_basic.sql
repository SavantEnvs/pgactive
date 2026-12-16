SELECT * FROM public.pgactive_regress_variables()

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$
	CREATE TABLE public.basic_dml (
		id serial primary key,
		other integer,
		data text,
		something interval
	);

$$);

COMMIT;

INSERT INTO basic_dml(other, data, something)
VALUES (5, 'foo', '1 minute'::interval),
       (4, 'bar', '12 weeks'::interval),
       (3, 'baz', '2 years 1 hour'::interval),
       (2, 'qux', '8 months 2 days'::interval),
       (1, NULL, NULL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

UPDATE basic_dml SET other = '4', data = NULL, something = '3 days'::interval WHERE id = 4;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

UPDATE basic_dml SET other = id, data = data || id::text;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

UPDATE basic_dml SET other = id, something = something - '10 seconds'::interval WHERE id < 3;

UPDATE basic_dml SET other = id, something = something + '10 seconds'::interval WHERE id > 3;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

DELETE FROM basic_dml WHERE id = 2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

DELETE FROM basic_dml WHERE id < 4;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

TRUNCATE basic_dml;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

9000,1,aaa,1 hour
9001,2,bbb,2 years
9002,3,ccc,3 minutes
9003,4,ddd,4 days
SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, other, data, something FROM basic_dml ORDER BY id;

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$DROP TABLE public.basic_dml;$$);

COMMIT;