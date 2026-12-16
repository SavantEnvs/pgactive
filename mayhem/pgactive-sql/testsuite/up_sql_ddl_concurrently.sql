SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE TABLE public.concurrently_test (
	id integer not null primary key
);

$DDL$);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX CONCURRENTLY concurrently_test_pkey;

CREATE INDEX CONCURRENTLY named_index ON concurrently_test(id);

SET pgactive.skip_ddl_replication = on;

DROP INDEX CONCURRENTLY concurrently_test_pkey;

RESET pgactive.skip_ddl_replication;

ALTER TABLE public.concurrently_test
DROP CONSTRAINT concurrently_test_pkey;

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
ALTER TABLE public.concurrently_test
DROP CONSTRAINT concurrently_test_pkey;

$DDL$);

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SET pgactive.skip_ddl_replication = on;

CREATE INDEX CONCURRENTLY named_index ON concurrently_test(id);

RESET pgactive.skip_ddl_replication;

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SET pgactive.skip_ddl_replication = on;

CREATE INDEX CONCURRENTLY named_index ON concurrently_test(id);

RESET pgactive.skip_ddl_replication;

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX CONCURRENTLY named_index;

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SET pgactive.skip_ddl_replication = on;

DROP INDEX CONCURRENTLY named_index;

RESET pgactive.skip_ddl_replication;

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;

SET pgactive.skip_ddl_replication = on;

DROP INDEX CONCURRENTLY named_index;

RESET pgactive.skip_ddl_replication;

SELECT relname FROM pg_class WHERE relname IN ('named_index', 'concurrently_test_pkey') AND relkind = 'i' ORDER BY relname;