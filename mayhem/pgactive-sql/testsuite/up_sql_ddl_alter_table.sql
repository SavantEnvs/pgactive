CREATE TABLE test_tbl(pk int primary key, dropping_col1 text, dropping_col2 text);

ALTER TABLE test_tbl ADD COLUMN col1 text;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ADD COLUMN col2 text;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ADD COLUMN col3_fail timestamptz NOT NULL DEFAULT now();

ALTER TABLE test_tbl ADD COLUMN serial_col_node1 SERIAL;

ALTER TABLE test_tbl DROP COLUMN dropping_col1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl DROP COLUMN dropping_col2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col1 SET NOT NULL;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col2 SET NOT NULL;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col1 DROP NOT NULL;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col2 DROP NOT NULL;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col1 SET DEFAULT 'abc';

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col2 SET DEFAULT 'abc';

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col1 DROP DEFAULT;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col2 DROP DEFAULT;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ADD CONSTRAINT test_const CHECK (true);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ADD CONSTRAINT test_const1 CHECK (true);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl DROP CONSTRAINT test_const;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl DROP CONSTRAINT test_const1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col1 SET NOT NULL;

CREATE UNIQUE INDEX test_idx ON test_tbl(col1);

ALTER TABLE test_tbl REPLICA IDENTITY USING INDEX test_idx;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN col2 SET NOT NULL;

CREATE UNIQUE INDEX test_idx1 ON test_tbl(col2);

ALTER TABLE test_tbl REPLICA IDENTITY USING INDEX test_idx1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl REPLICA IDENTITY DEFAULT;

DROP INDEX test_idx;

DROP INDEX test_idx1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE UNIQUE INDEX test_idx ON test_tbl(col1);

ALTER TABLE test_tbl REPLICA IDENTITY USING INDEX test_idx;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX test_idx;

CREATE USER test_user;

ALTER TABLE test_tbl OWNER TO test_user;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl RENAME COLUMN col1 TO foobar;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl RENAME CONSTRAINT test_tbl_pkey TO test_ddl_pk;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl(id int);

ALTER TABLE test_tbl ALTER COLUMN id SET STATISTICS 10;

ALTER TABLE test_tbl ALTER COLUMN id SET STATISTICS 0;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE test_tbl ALTER COLUMN id SET STATISTICS -1;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl;

CREATE TABLE test_inh_root (id int primary key, val1 varchar, val2 int);

CREATE TABLE test_inh_chld1 (child1col int) INHERITS (test_inh_root);

CREATE TABLE test_inh_chld2 () INHERITS (test_inh_chld1);

INSERT INTO test_inh_root(id, val1, val2)
SELECT x, x::text, x%4 FROM generate_series(1,10) x;

INSERT INTO test_inh_chld1(id, val1, val2, child1col)
SELECT x, x::text, x%4+1, x*2 FROM generate_series(11,20) x;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM test_inh_root;

SELECT * FROM test_inh_chld1;

SELECT * FROM test_inh_chld2;

SET pgactive.skip_ddl_replication = true;

ALTER TABLE test_inh_root ADD CONSTRAINT idchk CHECK (id > 0);

ALTER TABLE ONLY test_inh_chld1 ALTER COLUMN id SET DEFAULT 1;

ALTER TABLE ONLY test_inh_root DROP CONSTRAINT idchk;

RESET pgactive.skip_ddl_replication;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM test_inh_root;

SELECT * FROM test_inh_chld1;

SELECT * FROM test_inh_chld2;

ALTER TABLE public.test_inh_chld1 NO INHERIT public.test_inh_root;

SELECT pgactive.pgactive_replicate_ddl_command('ALTER TABLE public.test_inh_chld1 NO INHERIT public.test_inh_root;');

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = true;

SELECT pgactive.pgactive_replicate_ddl_command('ALTER TABLE public.test_inh_chld1 NO INHERIT public.test_inh_root;');

COMMIT;

SELECT * FROM test_inh_root;

SELECT * FROM test_inh_chld1;

SELECT * FROM test_inh_chld2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM test_inh_root;

SELECT * FROM test_inh_chld1;

SELECT * FROM test_inh_chld2;

DELETE FROM test_inh_root WHERE val2 = 0;

INSERT INTO test_inh_root(id, val1, val2) VALUES (200, 'root', 1);

INSERT INTO test_inh_chld1(id, val1, val2, child1col) VALUES (200, 'child', 0, 0);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT * FROM test_inh_root;

SELECT * FROM test_inh_chld1;

SELECT * FROM test_inh_chld2;

DROP TABLE test_inh_chld2;

DROP TABLE test_inh_chld1;

DROP TABLE test_inh_root;

DROP USER test_user;