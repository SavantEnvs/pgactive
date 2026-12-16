SELECT * FROM public.pgactive_regress_variables()

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$
	CREATE EXTENSION IF NOT EXISTS cube SCHEMA public;

	CREATE EXTENSION IF NOT EXISTS hstore SCHEMA public;

	CREATE TABLE public.contrib_dml (
		id serial primary key,
		fixed public.cube,
		variable public.hstore
	);

$$);

COMMIT;

INSERT INTO contrib_dml(fixed, variable)
VALUES ('(1,2)', 'a=>1,b=>2'),
       ('(3,4)', 'c=>3,d=>4'),
       ('(5,6)', 'e=>5,f=>6'),
       ('(7,8)', 'g=>7,h=>8'),
       ('(1,2,3)', 'a=>1,b=>2,c=>3'),
       ('(4,5,6)', 'c=>1,d=>2,e=>3'),
       (NULL, NULL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

UPDATE contrib_dml SET fixed = '(1,2,3,4)', variable = 'a=>NULL,b=>1' WHERE id = 1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

UPDATE contrib_dml SET fixed = cube_enlarge(fixed, 1, 1), variable = variable || 'x=>99' WHERE '1' <@ fixed;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

DELETE FROM contrib_dml WHERE id = 2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

DELETE FROM contrib_dml WHERE id < 4;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

TRUNCATE contrib_dml;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, fixed, variable FROM contrib_dml ORDER BY id;

BEGIN;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_replicate_ddl_command($$DROP TABLE public.contrib_dml;$$);

COMMIT;