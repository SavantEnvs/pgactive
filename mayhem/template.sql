CREATE EXTENSION pgactive CASCADE;
CREATE TABLE fuzz_t (a int PRIMARY KEY, b text);
CREATE TABLE fuzz_u (id bigint PRIMARY KEY, j jsonb, t text);
INSERT INTO fuzz_t SELECT g, 'row' || g FROM generate_series(1, 10) g;
CREATE ROLE fuzz_user;
-- The role the sql and ddl targets' sessions run as (pgactive_fuzz.c drops to it): it owns the
-- tables and the database and may use pgactive, but has no superuser-only rights.
ALTER TABLE fuzz_t OWNER TO fuzz_user;
ALTER TABLE fuzz_u OWNER TO fuzz_user;
ALTER DATABASE postgres OWNER TO fuzz_user;
GRANT CREATE, USAGE ON SCHEMA public TO fuzz_user;
GRANT USAGE ON SCHEMA pgactive TO fuzz_user;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pgactive TO fuzz_user;
GRANT ALL ON ALL TABLES IN SCHEMA pgactive TO fuzz_user;
GRANT ALL ON ALL SEQUENCES IN SCHEMA pgactive TO fuzz_user;
