ALTER SYSTEM
  SET pgactive.skip_ddl_replication = on;

SELECT current_database();

ALTER DATABASE postgres
  SET pgactive.skip_ddl_replication = on;

ALTER DATABASE postgres
  SET pgactive.skip_ddl_replication = off;

SELECT current_database();

ALTER DATABASE postgres
  RESET pgactive.skip_ddl_replication;

SELECT current_database();

SELECT current_database();

ALTER DATABASE regression
  SET pgactive.skip_ddl_replication = off;

SELECT current_database();

SELECT current_database();

ALTER DATABASE regression
  RESET pgactive.skip_ddl_replication;

SELECT current_database();

ALTER DATABASE regression
  SET pgactive.skip_ddl_replication = off;

ALTER SYSTEM
  SET pgactive.skip_ddl_replication = off;

ALTER SYSTEM
  RESET pgactive.skip_ddl_replication;

ALTER USER super
  SET pgactive.skip_ddl_replication = on;

ALTER USER super
  SET pgactive.skip_ddl_replication = off;

ALTER USER super
  RESET pgactive.skip_ddl_replication;

SET pgactive.skip_ddl_replication = on;

SET pgactive.skip_ddl_replication = off;

RESET pgactive.skip_ddl_replication;;