SELECT pgactive.pgactive_acquire_global_lock('');

SELECT pgactive.pgactive_acquire_global_lock(NULL);

SELECT pgactive.pgactive_acquire_global_lock('bogus');

BEGIN;

SET LOCAL pgactive.skip_ddl_replication = true;

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

ROLLBACK;

SELECT * FROM ddl_info;

BEGIN;

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('write_lock');

SELECT * FROM ddl_info;

ROLLBACK;

SELECT * FROM ddl_info;

BEGIN;

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

SELECT * FROM ddl_info;

COMMIT;

SELECT * FROM ddl_info;

BEGIN;

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('write_lock');

SELECT * FROM ddl_info;

ROLLBACK;

SELECT * FROM ddl_info;

BEGIN;

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('ddl_lock');

SAVEPOINT ddllock;

SELECT pgactive.pgactive_acquire_global_lock('write_lock');

SELECT * FROM ddl_info;

ROLLBACK TO SAVEPOINT ddllock;

SELECT * FROM ddl_info;

SELECT pgactive.pgactive_acquire_global_lock('write_lock');

SELECT * FROM ddl_info;

COMMIT;

SELECT * FROM ddl_info;