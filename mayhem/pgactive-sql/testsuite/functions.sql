SELECT pgactive.pgactive_version();

SELECT * FROM pgactive.pgactive_parse_slot_name('pgactive_16384_6295_1_16385__');

SELECT pgactive.pgactive_conninfo_cmp('host=a port=1', 'port=1 host=a');

SELECT pgactive.pgactive_get_table_replication_sets('fuzz_t');

SELECT * FROM pgactive.pgactive_get_replication_set_tables(ARRAY['default']);

SELECT pgactive.pgactive_variant()