SELECT * FROM public.pgactive_regress_variables()

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$
	CREATE TABLE public.test (
		id TEXT,
		ts TIMESTAMP DEFAULT ('now'::TEXT)::TIMESTAMP,
		PRIMARY KEY (id)
	);

$$);

COMMIT;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

INSERT INTO test (id, ts) VALUES ('row', '1970-07-21 12:00:00');

INSERT INTO test (id) VALUES ('broken');

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id FROM test ORDER BY ts;

DELETE FROM test WHERE id = 'row';

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id FROM test ORDER BY ts;

SELECT id FROM test ORDER BY ts;

DELETE FROM test WHERE id = 'broken';

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id FROM test ORDER BY ts;

SELECT id FROM test ORDER BY ts;

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$DROP TABLE public.test;$$);

COMMIT;