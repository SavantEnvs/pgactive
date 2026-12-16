CREATE TABLE public.test (test_id SERIAL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT relname, relkind FROM pg_class WHERE relname = 'test_test_id_seq';

ALTER TABLE public.test  DROP COLUMN test_id;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT relname, relkind FROM pg_class WHERE relname = 'test_test_id_seq';

DROP TABLE public.test;

CREATE TABLE public.test (test_id SERIAL NOT NULL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER TABLE public.test ADD CONSTRAINT test_pkey PRIMARY KEY (test_id);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE public.test;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE SEQUENCE public.test_seq increment 10;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

ALTER SEQUENCE public.test_seq increment by 10;

ALTER SEQUENCE public.test_seq minvalue 0;

ALTER SEQUENCE public.test_seq maxvalue 1000000;

ALTER SEQUENCE public.test_seq restart;

ALTER SEQUENCE public.test_seq cache 10;

ALTER SEQUENCE public.test_seq cycle;

ALTER SEQUENCE public.test_seq RENAME TO renamed_test_seq;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP SEQUENCE public.renamed_test_seq;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE SEQUENCE public.test_seq;

DROP TABLE IF EXISTS public.test_tbl;

CREATE TABLE public.test_tbl (a int DEFAULT pgactive.pgactive_snowflake_id_nextval('public.test_seq'),b text);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

INSERT INTO test_tbl(b) VALUES('abc');

SELECT count(*) FROM test_tbl;

DROP TABLE public.test_tbl;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE public.test_tbl (a bigint DEFAULT pgactive.pgactive_snowflake_id_nextval('public.test_seq'),b text);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

INSERT INTO test_tbl(b) VALUES('abc');

SELECT count(*) FROM test_tbl;

DROP SEQUENCE public.test_seq CASCADE;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);