#!/usr/bin/env bash
# Builds PostgreSQL (the host server pgactive runs in) and pgactive against it, both with
# $SANITIZER_FLAGS (PostgreSQL without --enable-cassert, see step 1), then the AFL harness `pgactive_fuzz` and a template
# data directory with pgactive preloaded and the extension created. Re-runnable and offline.
set -euo pipefail
[ -n "${SOURCE_DATE_EPOCH:-}" ] || unset SOURCE_DATE_EPOCH
: "${MAYHEM_JOBS:=$(nproc)}"
: "${CC:=clang}" "${CXX:=clang++}"
SANITIZER_FLAGS="${SANITIZER_FLAGS-"-fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer -g"}"
: "${DEBUG_FLAGS:=-g -gdwarf-3}"
SRC=${SRC:-/mayhem}
PG_VER=17.12
PG_SRC=/opt/toolchains/deps/postgresql-${PG_VER}/src
OUT=$SRC/mayhem/build            # gitignored (mayhem/.gitignore)
PGB=$OUT/pg                      # PostgreSQL out-of-tree build
PREFIX=$OUT/pg-install           # PostgreSQL install (pgactive installs into it too)
mkdir -p "$OUT" "$PGB"

# Sanitizer runtime pieces: LSan off at build time (leaks are not this fleet's bug class).
$CXX $SANITIZER_FLAGS $DEBUG_FLAGS -c "$SRC/mayhem/lsan_off.cc" -o "$OUT/lsan_off.o"
# -fsanitize=function flags PostgreSQL's fmgr calls through PGFunction pointers (by design);
# every other UBSan check and ASan stay on and halting.
SAN="$SANITIZER_FLAGS"; [ -n "$SAN" ] && SAN="$SAN -fno-sanitize=function"
PGCFLAGS="-O1 $DEBUG_FLAGS $SAN"

# 1. PostgreSQL. No --enable-cassert: with asserts, pgactive's _PG_init() fails
#    Assert(IsPostmasterEnvironment && !IsUnderPostmaster) (pgactive_supervisor.c) in every
#    single-user session, which is how the harness runs it. ASan + UBSan stay on.
if [ ! -f "$PGB/config.status" ]; then
  (cd "$PGB" && "$PG_SRC/configure" --prefix="$PREFIX" --enable-debug \
      --without-readline --without-icu --without-zlib --without-zstd --without-lz4 \
      CC="$CC" CFLAGS="$PGCFLAGS" LDFLAGS_EX="$OUT/lsan_off.o" LDFLAGS_SL="" >/dev/null)
fi
make -s -C "$PGB" -j"$MAYHEM_JOBS" >/dev/null
make -s -C "$PGB" install >/dev/null
# pgactive.so carries AFL instrumentation, so the server that loads it (initdb, pg_ctl, test.sh)
# must provide the AFL runtime: relink the plain postgres binary with afl-clang-fast.
rm -f "$PGB/src/backend/postgres"
make -s -C "$PGB/src/backend" postgres CC=afl-clang-fast >/dev/null
install -m 755 "$PGB/src/backend/postgres" "$PREFIX/bin/postgres"
PG_CONFIG=$PREFIX/bin/pg_config

# 2. pgactive (in-tree PGXS build), AFL-instrumented so its edges drive the fuzzer.
cd "$SRC"
[ -f Makefile ] || ./configure PG_CONFIG="$PG_CONFIG" >/dev/null
make -s -j"$MAYHEM_JOBS" CC=afl-clang-fast PG_CONFIG="$PG_CONFIG" all >/dev/null
make -s CC=afl-clang-fast PG_CONFIG="$PG_CONFIG" install >/dev/null

# 3. The harness: PostgreSQL's own main() renamed to pg_real_main and linked with every backend
#    object, so `pgactive_fuzz` is a postgres binary that runs one single-user session per input.
cd "$PGB"   # objfiles.txt paths are relative to the top build dir
objs=()
for f in src/backend/*/objfiles.txt src/timezone/objfiles.txt; do
  for o in $(cat "$f"); do
    case "$o" in */main/main.o) ;; *) objs+=("$o") ;; esac
  done
done
objcopy --redefine-sym main=pg_real_main src/backend/main/main.o "$OUT/pg_main.o"
PKGLIBDIR=$("$PG_CONFIG" --pkglibdir)
LIBS=$(sed -n 's/^LIBS = //p' "$PGB/src/Makefile.global")
afl-clang-fast $PGCFLAGS \
  -DTEMPLATE_DIR="\"$OUT/template\"" -c "$SRC/mayhem/harnesses/pgactive_fuzz.c" -o "$OUT/pgactive_fuzz.o"
afl-clang-fast $PGCFLAGS -o "$PREFIX/bin/pgactive_fuzz" "$OUT/pgactive_fuzz.o" "$OUT/pg_main.o" \
  "${objs[@]}" \
  "$PGB/src/port/libpgport_srv.a" "$PGB/src/common/libpgcommon_srv.a" \
  "$OUT/lsan_off.o" -Wl,--export-dynamic $LIBS -ldl \
  -Wl,--no-as-needed "$PKGLIBDIR/pgactive.so" -Wl,-rpath,"$PKGLIBDIR"
cd "$SRC"

# 4. Template data directory: pgactive preloaded, extension created and a table whose TRUNCATE
#    trigger the event trigger installed (event triggers only fire under a postmaster).
TPL=$OUT/template
# The relinked postgres has no deferred fork server, so its AFL runtime would refuse the later
# dlopen() of the instrumented pgactive.so; outside afl-fuzz that check is meaningless.
export AFL_IGNORE_PROBLEMS=1
rm -rf "$TPL" "$OUT/sock" "$OUT/template.log"; mkdir -p "$OUT/sock"
"$PREFIX/bin/initdb" -D "$TPL" -A trust --no-sync --no-instructions -E UTF8 --locale=C >/dev/null
cat >> "$TPL/postgresql.conf" <<CONF
shared_preload_libraries = 'pgactive'
track_commit_timestamp = on
wal_level = logical
max_worker_processes = 20
max_replication_slots = 10
max_wal_senders = 10
fsync = off
listen_addresses = ''
CONF
"$PREFIX/bin/pg_ctl" -D "$TPL" -o "-k $OUT/sock" -l "$OUT/template.log" -w start >/dev/null
trap '"$PREFIX/bin/pg_ctl" -D "$TPL" -m fast -w stop >/dev/null 2>&1 || true' EXIT
"$PREFIX/bin/psql" -X -q -v ON_ERROR_STOP=1 -h "$OUT/sock" -d postgres -f "$SRC/mayhem/template.sql"
"$PREFIX/bin/pg_ctl" -D "$TPL" -m fast -w stop >/dev/null
trap - EXIT
rm -f "$TPL"/postmaster.opts "$TPL"/log/* 2>/dev/null || true
chmod -R a+rX "$TPL"
echo "built $PREFIX/bin/pgactive_fuzz"
