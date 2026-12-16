CREATE TABLE test_tbl_simple_create(val int);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_simple_create;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE UNLOGGED TABLE test_tbl_unlogged(val int);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_simple_pk(val int PRIMARY KEY);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_simple_pk;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_combined_pk(val int, val1 int, PRIMARY KEY (val, val1));

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_combined_pk;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_serial(val SERIAL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_serial;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_serial(val SERIAL);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_serial_pk(val SERIAL PRIMARY KEY);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_serial_pk;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_serial_combined_pk(val SERIAL, val1 INTEGER, PRIMARY KEY (val, val1));

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TABLE test_tbl_create_index (val int, val2 int);

CREATE UNIQUE INDEX test1_idx ON test_tbl_create_index(val);

CREATE INDEX test2_idx ON test_tbl_create_index (lower(val2::text));

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX test1_idx;

DROP INDEX test2_idx;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE INDEX test1_idx ON test_tbl_create_index(val, val2);

CREATE INDEX test2_idx ON test_tbl_create_index USING gist (val, UPPER(val2::text));

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX test1_idx;

DROP INDEX CONCURRENTLY test2_idx;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE INDEX CONCURRENTLY test1_idx ON test_tbl_create_index(val, val2);

CREATE UNIQUE INDEX CONCURRENTLY test2_idx ON test_tbl_create_index (lower(val2::text));

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP INDEX CONCURRENTLY test1_idx;

DROP INDEX CONCURRENTLY test2_idx;

DROP TABLE test_tbl_create_index;

CREATE TABLE test_simple_create_with_arrays_tbl(val int[], val1 text[]);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_simple_create_with_arrays_tbl;

CREATE TYPE test_t AS ENUM('a','b','c');

CREATE TABLE test_simple_create_with_enums_tbl(val test_t, val1 test_t);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_simple_create_with_enums_tbl;

DROP TYPE test_t;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE TYPE test_t AS (f1 text, f2 float, f3 integer);

CREATE TABLE test_simple_create_with_composites_tbl(val test_t, val1 test_t);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_simple_create_with_composites_tbl;

DROP TYPE test_t;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_serial;

DROP TABLE test_tbl_serial_combined_pk;

CREATE TABLE test_tbl_inh_parent(f1 text, f2 date DEFAULT '2014-01-02');

CREATE TABLE test_tbl_inh_chld1(f1 text, f2 date DEFAULT '2014-01-02') INHERITS (test_tbl_inh_parent);

CREATE TABLE test_tbl_inh_chld2(f1 text, f2 date) INHERITS (test_tbl_inh_parent);

CREATE TABLE test_tbl_inh_chld3(f1 text) INHERITS (test_tbl_inh_parent, test_tbl_inh_chld1);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE RULE test_tbl_inh_parent_rule_ins_1 AS ON INSERT TO test_tbl_inh_parent
          WHERE (f1 LIKE '%1%') DO INSTEAD
          INSERT INTO test_tbl_inh_chld1 VALUES (NEW.*);

CREATE RULE test_tbl_inh_parent_rule_ins_2 AS ON INSERT TO test_tbl_inh_parent
          WHERE (f1 LIKE '%2%') DO INSTEAD
          INSERT INTO test_tbl_inh_chld2 VALUES (NEW.*);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE test_tbl_inh_chld1;

DROP TABLE test_tbl_inh_parent CASCADE;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SHOW default_with_oids;

CREATE TABLE tbl_with_oids() WITH oids;

CREATE TABLE tbl_without_oids() WITHOUT oids;

DROP TABLE tbl_without_oids;

CREATE TABLE tbl_without_oids();

DROP TABLE tbl_without_oids;

SET default_with_oids = true;

CREATE TABLE tbl_with_oids() WITH OIDS;

CREATE TABLE tbl_without_oids() WITHOUT oids;

DROP TABLE tbl_without_oids;

SET default_with_oids = false;

CREATE TABLE tbl_showfillfactor (name char(500), unique (name) with (fillfactor=65)) with (fillfactor=75);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP TABLE tbl_showfillfactor;

CREATE AGGREGATE test_avg (
   sfunc = int4_avg_accum, basetype = int4, stype = _int8,
   finalfunc = int8_avg,
   initcond1 = '{0,0}',
   sortop = =
);

CREATE AGGREGATE test_sum (
   sfunc1 = int4pl, basetype = int4, stype1 = int4,
   initcond1 = '0'
);

CREATE AGGREGATE test_cnt (*) (
   sfunc = int8inc, stype = int8,
   initcond = '0'
);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP AGGREGATE test_avg(int4);

DROP AGGREGATE test_sum(int4);

DROP AGGREGATE test_cnt(*);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

create type aggtype as (a integer, b integer, c text);

create function aggf_trans(aggtype[],integer,integer,text) returns aggtype[]
as 'select array_append($1,ROW($2,$3,$4)::aggtype)'
language sql strict immutable;

create function aggfns_trans(aggtype[],integer,integer,text) returns aggtype[]
as 'select array_append($1,ROW($2,$3,$4)::aggtype)'
language sql immutable;

create aggregate test_aggfstr(integer,integer,text) (
   sfunc = aggf_trans, stype = aggtype[],
   initcond = '{}'
);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP AGGREGATE test_aggfstr(integer,integer,text);

DROP FUNCTION aggf_trans(aggtype[],integer,integer,text);

DROP FUNCTION aggfns_trans(aggtype[],integer,integer,text);

DROP TYPE aggtype;

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

CREATE OPERATOR ## (
   leftarg = path,
   rightarg = path,
   procedure = path_inter,
   commutator = ##
);

CREATE OPERATOR @#@ (
   rightarg = int8,		-- left unary
   procedure = factorial
);

CREATE OPERATOR #@# (
   leftarg = int8,		-- right unary
   procedure = factorial
);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

DROP OPERATOR ##(path, path);

DROP OPERATOR @#@(none,int8);

DROP OPERATOR #@#(int8,none);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);