SELECT datname, node_seq_id
FROM pgactive.pgactive_nodes
INNER JOIN pg_database ON (node_dboid = pg_database.oid);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE SEQUENCE public.dummy_seq;

$DDL$);

WITH vals(val) AS (
   SELECT pgactive.pgactive_snowflake_id_nextval('dummy_seq'::regclass)
   FROM generate_series(1, (2 ^ 14)::bigint * 2)
   OFFSET 0
)
SELECT val, 'duplicate'
FROM vals
GROUP BY val
HAVING count(val) > 1
UNION ALL
SELECT count(distinct VAL), 'ndistinct'
FROM vals;

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE SEQUENCE public.dummy_seq2;

$DDL$);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE TABLE public.seqvalues (id bigint);

$DDL$);

SELECT node_seq_id FROM pgactive.pgactive_nodes
WHERE (node_sysid, node_timeline, node_dboid) = pgactive.pgactive_get_local_nodeid();

INSERT INTO seqvalues(id)
SELECT pgactive._pgactive_snowflake_id_nextval_private('dummy_seq2'::regclass, '530605914245317'::bigint)
FROM generate_series(0, (2 ^ 14)::bigint - 2);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE UNIQUE INDEX ON public.seqvalues(id);

$DDL$);

INSERT INTO seqvalues(id)
SELECT pgactive._pgactive_snowflake_id_nextval_private('dummy_seq2'::regclass, '530605914245317'::bigint);

SELECT last_value FROM dummy_seq2;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT node_seq_id FROM pgactive.pgactive_nodes
WHERE (node_sysid, node_timeline, node_dboid) = pgactive.pgactive_get_local_nodeid();

SELECT last_value FROM dummy_seq2;

INSERT INTO seqvalues(id)
SELECT pgactive._pgactive_snowflake_id_nextval_private('dummy_seq2'::regclass, '530605914245317'::bigint)
FROM generate_series(0, (2 ^ 14)::bigint - 2);

SELECT last_value FROM dummy_seq2;

SELECT count(id) FROM seqvalues;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT count(id) FROM seqvalues;