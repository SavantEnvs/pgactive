SECURITY LABEL FOR pgactive ON TABLE fuzz_u IS '{"sets": ["a", "b"]}';

CREATE TABLE t2 (id int PRIMARY KEY, v text);

ALTER TABLE t2 ADD COLUMN w int;

TRUNCATE t2;

TRUNCATE t2;

DROP TABLE t2