SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE SCHEMA "some $SCHEMA";

$DDL$);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
CREATE TABLE "some $SCHEMA"."table table table" ("a column" integer);

$DDL$);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
DROP VIEW public.ddl_info;

$DDL$);

DROP EXTENSION pgactive;

SELECT node_name, node_status FROM pgactive.pgactive_nodes ORDER BY node_name;

SELECT pgactive.pgactive_detach_nodes(ARRAY['node-regression']);

SELECT pgactive.pgactive_detach_nodes(ARRAY['node-nosuch']);

SELECT node_name, node_status FROM pgactive.pgactive_nodes ORDER BY node_name;

SELECT pgactive.pgactive_detach_nodes(ARRAY['node-pg']);

SELECT pgactive.pgactive_is_active_in_db();

DO
$$
DECLARE
    timeout integer := 180;

BEGIN
    WHILE timeout > 0
    LOOP
        IF (SELECT count(*) FROM pgactive.pgactive_get_replication_lag_info() WHERE node_name = 'node-pg') = 0 THEN
            RAISE NOTICE 'Downstream replication slot vanished on the upstream';

            EXIT;

        END IF;

        PERFORM pg_sleep(1);

        timeout := timeout - 1;

    END LOOP;

    IF timeout = 0 THEN
        RAISE EXCEPTION 'Timed out waiting for replication disconnect';

    END IF;

END;

$$
LANGUAGE plpgsql;

SELECT node_status FROM pgactive.pgactive_nodes WHERE node_name = 'node-pg'; -- 'k'

SELECT COUNT(*) = 1 AS OK FROM pgactive.pgactive_nodes
    WHERE node_name = 'node-pg' AND node_status IN('k', 'r');  -- 'k' or 'r'

SELECT COUNT(*) = 0 AS OK FROM pgactive.pgactive_get_replication_lag_info() WHERE node_name = 'node-pg'; -- EMPTY

SELECT count(*) FROM pg_stat_activity WHERE application_name = 'node-regression:send'; -- EMPTY

SELECT pgactive.pgactive_detach_nodes(ARRAY['node-pg']);

DROP EXTENSION pgactive;

SELECT pgactive.pgactive_is_active_in_db();

BEGIN;

SET LOCAL client_min_messages = 'ERROR';

SELECT pgactive.pgactive_remove(true);

COMMIT;

SELECT pgactive.pgactive_is_active_in_db();

DROP EXTENSION pgactive;