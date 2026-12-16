#!/usr/bin/env bash
# Functional oracle for pgactive: known-answer checks of pgactive's SQL functions, security-label
# parser, TRUNCATE trigger and DDL wrapper, run in a PostgreSQL single-user session (the same
# server and pgactive.so build.sh produced) on a fresh copy of build.sh's template data directory.
# Emits a CTRF report; exit non-zero iff any check failed.
set -uo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
SRC=${SRC:-/mayhem}
cd "$SRC"

emit_ctrf() {
  local tool="$1" passed="$2" failed="$3" skipped="${4:-0}" pending="${5:-0}" other="${6:-0}"
  local tests=$(( passed + failed + skipped + pending + other ))
  cat > "${CTRF_REPORT:-$SRC/ctrf-report.json}" <<JSON
{
  "results": {
    "tool": { "name": "$tool" },
    "summary": {
      "tests": $tests,
      "passed": $passed,
      "failed": $failed,
      "pending": $pending,
      "skipped": $skipped,
      "other": $other
    }
  }
}
JSON
  printf 'CTRF {"results":{"tool":{"name":"%s"},"summary":{"tests":%d,"passed":%d,"failed":%d,"pending":%d,"skipped":%d,"other":%d}}}\n' \
    "$tool" "$tests" "$passed" "$failed" "$pending" "$skipped" "$other"
  [ "$failed" -eq 0 ]
}

OUT=$SRC/mayhem/build
POSTGRES=$OUT/pg-install/bin/postgres
[ -x "$POSTGRES" ] && [ -d "$OUT/template" ] || { echo "missing $POSTGRES or template: run mayhem/build.sh" >&2; exit 1; }
export AFL_IGNORE_PROBLEMS=1   # postgres is linked with the AFL runtime (see build.sh)

work=$(mktemp -d "${TMPDIR:-/tmp}/pgactive-test.XXXXXX")
trap 'rm -rf "$work"' EXIT
cp -r "$OUT/template" "$work/data"; chmod 700 "$work/data"

# Each check: a query returning one column `v`, and the exact value expected.
# Session 0 runs with the defaults; session 1 with pgactive.skip_ddl_replication=off (it can
# only be turned off globally, so on the command line).
names=(); queries=(); expect=(); session=()
add() { names+=("$1"); queries+=("$2"); expect+=("$3"); session+=("${4:-0}"); }
add version            "SELECT substr(pgactive.pgactive_version(), 1, 4) AS v" "2.1."
add format_slot_name   "SELECT pgactive.pgactive_format_slot_name('6295', 1, 16385, 16384, '') AS v" "pgactive_16384_6295_1_16385__"
add parse_slot_name    "SELECT concat_ws(',', remote_sysid, remote_timeline, remote_dboid, local_dboid) AS v FROM pgactive.pgactive_parse_slot_name('pgactive_16384_6295_2_16385__')" "6295,2,16385,16384"
add format_replident   "SELECT pgactive.pgactive_format_replident_name('6295', 1, 16385, 16384, '') AS v" "pgactive_6295_1_16385_16384_"
add parse_replident    "SELECT concat_ws(',', remote_sysid, remote_timeline, remote_dboid, local_dboid) AS v FROM pgactive.pgactive_parse_replident_name('pgactive_6295_3_16385_16384_')" "6295,3,16385,16384"
add bad_slot_name      "DO \$\$BEGIN PERFORM pgactive.pgactive_parse_slot_name('pgactive_x'); RAISE EXCEPTION 'accepted'; EXCEPTION WHEN others THEN IF SQLERRM LIKE 'could not parse slot name%' THEN RAISE NOTICE 'ok'; ELSE RAISE; END IF; END\$\$;

SELECT 'rejected' AS v" "rejected"
add conninfo_cmp       "SELECT pgactive.pgactive_conninfo_cmp('host=a port=1', 'port=1 host=a')::text || pgactive.pgactive_conninfo_cmp('host=a', 'host=b')::text AS v" "truefalse"
add seclabel_sets      "SECURITY LABEL FOR pgactive ON TABLE fuzz_t IS '{\"sets\": [\"s1\", \"s2\"]}';

SELECT pgactive.pgactive_get_table_replication_sets('fuzz_t')::text AS v" "{s1,s2,all}"
add seclabel_reject    "DO \$\$BEGIN SECURITY LABEL FOR pgactive ON TABLE fuzz_t IS '{\"bogus\": 1}'; EXCEPTION WHEN others THEN RAISE NOTICE '%', SQLERRM; END\$\$;

SELECT pgactive.pgactive_get_table_replication_sets('fuzz_t')::text AS v" "{s1,s2,all}"
add truncate_trigger   "SELECT count(*)::text AS v FROM pg_trigger WHERE tgrelid = 'fuzz_t'::regclass AND tgname LIKE 'truncate_trigger_%'" "1"
add truncate_twice     "TRUNCATE fuzz_t;

TRUNCATE fuzz_t;

SELECT count(*)::text AS v FROM fuzz_t" "0"
add ddl_rejected       "SELECT pgactive.pgactive_replicate_ddl_command('CREATE TABLE public.ddl_a(x int);');

SELECT count(*)::text AS v FROM pg_class WHERE relname = 'ddl_a'" "0"
add ddl_command        "SELECT pgactive.pgactive_replicate_ddl_command('CREATE TABLE public.ddl_b(x int);');

SELECT count(*)::text AS v FROM pg_class WHERE relname = 'ddl_b'" "1" 1

: > "$work/out"
for sess in 0 1; do
  script=$work/script$sess.sql
  : > "$script"
  for i in "${!names[@]}"; do
    [ "${session[$i]}" = "$sess" ] || continue
    printf "SELECT 'BEGIN-%s' AS marker;\n\n%s;\n\n" "${names[$i]}" "${queries[$i]}" >> "$script"
  done
  extra=(); [ "$sess" = 1 ] && extra=(-c pgactive.skip_ddl_replication=off)
  "$POSTGRES" --single -j -D "$work/data" -c exit_on_error=off "${extra[@]}" postgres < "$script" >> "$work/out" 2>&1
  rc=$?
  [ $rc -eq 0 ] || { echo "postgres --single (session $sess) exited $rc" >&2; tail -20 "$work/out" >&2; }
done

passed=0; failed=0
for i in "${!names[@]}"; do
  n=${names[$i]}
  # the last `v = "..."` value printed between this check's marker and the next one
  got=$(awk -v b="marker = \"BEGIN-$n\"" '
      index($0, b) { on = 1; next }
      on && /marker = "BEGIN-/ { exit }
      on && match($0, /^[ \t]*1: v = "/) { s = substr($0, RLENGTH + 1); sub(/"\t.*$/, "", s); v = s }
      END { print v }' "$work/out")
  if [ "$got" = "${expect[$i]}" ]; then
    passed=$((passed + 1)); echo "PASS $n"
  else
    failed=$((failed + 1)); echo "FAIL $n: expected '${expect[$i]}', got '$got'"
  fi
done

# The fuzz harness itself: in sql/ddl mode the session must drop to the plain role fuzz_user
# before the input runs (pgactive_fuzz.c), even after a failed statement and RESET/SET SESSION
# AUTHORIZATION, and must still be able to TRUNCATE fuzz_t (pgactive's TRUNCATE trigger). A
# session that sees what it expects turns exit_on_error on and raises, so it ends with FATAL
# (exit 1), which the harness passes on as its exit code; otherwise it exits 0.
FUZZ=$OUT/pg-install/bin/pgactive_fuzz
harness_check() {  # name, mode, input, expected exit code
  printf '%s' "$3" > "$work/harness-in"
  "$FUZZ" "$2" "$work/harness-in" 2>>"$work/harness-err"
  local rc=$?
  if [ "$rc" = "$4" ]; then passed=$((passed + 1)); echo "PASS $1"
  else failed=$((failed + 1)); echo "FAIL $1: harness exited $rc, expected $4"; tail -5 "$work/harness-err"; fi
}
[ -x "$FUZZ" ] || { echo "missing $FUZZ: run mayhem/build.sh" >&2; exit 1; }
quit_if="PERFORM set_config('exit_on_error', 'on', false); RAISE EXCEPTION 'check passed'"
harness_check harness_drops_superuser sql "SELECT 1/0;

RESET SESSION AUTHORIZATION;

SET SESSION AUTHORIZATION DEFAULT;

SET ROLE NONE;

DO \$\$BEGIN IF session_user = 'fuzz_user' AND current_user = 'fuzz_user' AND NOT (SELECT rolsuper FROM pg_roles WHERE rolname = current_user) THEN $quit_if; END IF; END\$\$" 1
harness_check harness_ddl_drops_superuser ddl "DO \$\$BEGIN IF current_user = 'fuzz_user' THEN $quit_if; END IF; END\$\$" 1
harness_check harness_truncate_twice sql "TRUNCATE fuzz_t;

TRUNCATE fuzz_t;

DO \$\$BEGIN IF (SELECT count(*) FROM fuzz_t) = 0 THEN $quit_if; END IF; END\$\$" 1
# Writing outside the scratch directory fails in the harness, but works for the superuser.
"$FUZZ" sql <(printf "COPY (SELECT 1) TO '%s'" "$work/escape-harness") 2>>"$work/harness-err"
printf "COPY (SELECT 1) TO '%s';\n\n" "$work/escape-super" | "$POSTGRES" --single -j -D "$work/data" postgres >/dev/null 2>&1
if [ ! -e "$work/escape-harness" ] && [ -e "$work/escape-super" ]; then passed=$((passed + 1)); echo "PASS harness_no_server_file_write"
else failed=$((failed + 1)); echo "FAIL harness_no_server_file_write: harness file $( [ -e "$work/escape-harness" ] && echo written || echo absent), superuser file $( [ -e "$work/escape-super" ] && echo written || echo absent)"; fi

emit_ctrf "pgactive-single-user-sql" "$passed" "$failed" 0
