CREATE USER nonsuper;

CREATE USER super SUPERUSER;

GRANT ALL ON SCHEMA public TO nonsuper;

GRANT ALL ON SCHEMA public TO nonsuper;

CREATE EXTENSION btree_gist;

CREATE EXTENSION pgactive;

CREATE EXTENSION btree_gist;

CREATE EXTENSION pgactive;

SELECT * FROM pgactive.pgactive_get_global_locks_info();

CREATE DATABASE test;

CREATE EXTENSION pgactive;

SELECT pgactive.pgactive_get_local_nodeid();

SELECT pgactive.pgactive_get_replication_lag_info();

SELECT pgactive.pgactive_skip_changes('unknown', 0, 0, '0/FFFFFFFF');

SELECT pgactive.pgactive_get_global_locks_info();

DROP DATABASE test;