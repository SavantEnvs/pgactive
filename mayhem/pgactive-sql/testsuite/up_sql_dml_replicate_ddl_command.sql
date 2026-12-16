SELECT * FROM public.pgactive_regress_variables()

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
  CREATE TABLE public.foo(id integer PRIMARY KEY, bar integer);

  INSERT INTO public.foo(id, bar) VALUES (1, 42);

$DDL$);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
  CREATE TABLE public.foo(id integer PRIMARY KEY, bar integer);

$DDL$);

INSERT INTO foo(id, bar) VALUES (1, 42);

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
  SET LOCAL search_path = 'public';

  ALTER TABLE foo ADD COLUMN baz integer;

  UPDATE foo SET baz = bar;

  ALTER TABLE foo DROP COLUMN bar;

$DDL$);

BEGIN;

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
  SET LOCAL search_path = 'public';

  ALTER TABLE foo ADD COLUMN baz integer;

$DDL$);

UPDATE foo SET baz = bar;

SELECT pgactive.pgactive_replicate_ddl_command($DDL$
  SET LOCAL search_path = 'public';

  ALTER TABLE foo DROP COLUMN bar;

$DDL$);

COMMIT;