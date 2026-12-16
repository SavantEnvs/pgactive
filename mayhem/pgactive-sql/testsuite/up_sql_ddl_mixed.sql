CREATE TABLE add_column (
    id serial primary key,
    data text
);

INSERT INTO add_column (data) SELECT generate_series(1,100,10);

ALTER TABLE add_column ADD COLUMN other varchar(100);

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, data, other FROM add_column ORDER BY id;

UPDATE add_column SET other = 'foobar';

SELECT pgactive.pgactive_wait_for_slots_confirmed_flush_lsn(NULL,NULL);

SELECT id, data, other FROM add_column ORDER BY id;

DROP TABLE add_column;

CREATE PUBLICATION mypub FOR ALL TABLES;

CREATE SUBSCRIPTION mysub CONNECTION '' PUBLICATION mypub;

ALTER SUBSCRIPTION mysub REFRESH PUBLICATION;

DROP PUBLICATION mypub;

CREATE EXTENSION pglogical;