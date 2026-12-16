SELECT * FROM public.pgactive_regress_variables()

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE TABLE public.desync (
   id integer primary key not null,
   n1 integer not null
);

$DDL$);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ADD COLUMN dropme integer;

COMMIT;

INSERT INTO desync(id, n1, dropme) VALUES (1, 1, NULL);

SELECT * FROM desync ORDER BY id;

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync DROP COLUMN dropme;

COMMIT;

INSERT INTO desync(id, n1) VALUES (2, 2);

SELECT * FROM desync ORDER BY id;

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

INSERT INTO desync(id, n1) VALUES (3, 3);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

BEGIN;

SET LOCAL statement_timeout = '10s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ADD COLUMN dropme integer;

ALTER TABLE desync DROP COLUMN dropme;

COMMIT;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

BEGIN;

SET LOCAL statement_timeout = '10s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

SELECT * FROM desync ORDER BY id;

DELETE FROM desync;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ADD COLUMN dropme2 integer;

ALTER TABLE desync ALTER COLUMN dropme2 SET NOT NULL;

COMMIT;

INSERT INTO desync(id, n1, dropme2) VALUES (4, 4, 4);

SELECT * FROM desync ORDER BY id;

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

INSERT INTO desync(id, n1) VALUES (5, 5);

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ADD COLUMN dropme2 integer;

COMMIT;

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ALTER COLUMN dropme2 SET DEFAULT 0;

COMMIT;

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = on;

ALTER TABLE desync ALTER COLUMN dropme2 DROP NOT NULL;

COMMIT;

BEGIN;

SET LOCAL statement_timeout = '2s';

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM desync ORDER BY id;

SELECT * FROM desync ORDER BY id;