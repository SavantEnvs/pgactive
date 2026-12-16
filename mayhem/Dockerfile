# syntax=docker/dockerfile:1.7
# Commit image for pgactive (a PostgreSQL extension). pgactive only runs inside a PostgreSQL
# backend, so the image carries PostgreSQL's pinned source under /opt/toolchains/deps and
# mayhem/build.sh builds it with ASan+UBSan but WITHOUT --enable-cassert (pgactive's _PG_init
# asserts in single-user mode under cassert, see build.sh), next to pgactive under /mayhem.
FROM ghcr.io/savantenvs/base:20261023

ARG COMMIT
ARG REPO_URL
ARG SOURCE_DATE_EPOCH
ARG SANITIZER_FLAGS
ARG COVERAGE_FLAGS=
ARG MAYHEM_JOBS=

# PostgreSQL source: pgactive's host server (it also needs PGXS + pg_config from the same build).
USER root
# pgactive_dump (pgactive's bundled pg_dump) links -lzstd/-llz4 unconditionally.
RUN [ -n "$SOURCE_DATE_EPOCH" ] && repro-sources-list.sh || true ; \
    apt-get update && apt-get install -yq --no-install-recommends libzstd-dev liblz4-dev \
 && rm -rf /var/lib/apt/lists/*
ARG PG_VER=17.12
ARG PG_SHA256=9cf136a703d8ee2f83465c43be4e9e8e7930c82b0bfba13be7e2537be769ac55
RUN d=/opt/toolchains/deps/postgresql-${PG_VER} && mkdir -p "$d/src" \
 && curl -fsSL -o /tmp/pg.tar.bz2 https://ftp.postgresql.org/pub/source/v${PG_VER}/postgresql-${PG_VER}.tar.bz2 \
 && echo "${PG_SHA256}  /tmp/pg.tar.bz2" | sha256sum -c - \
 && tar -xjf /tmp/pg.tar.bz2 --strip-components=1 -C "$d/src" \
 && rm -f /tmp/pg.tar.bz2 && chmod -R a+rX,go-w "$d"
USER mayhem

WORKDIR /mayhem
COPY --chown=2000:2000 . /mayhem

RUN if [ -x /opt/mayhem/ccache/prefill ]; then /opt/mayhem/ccache/prefill bash mayhem/build.sh; \
    else bash mayhem/build.sh; fi

RUN if [ -f mayhem/test.sh ]; then bash mayhem/test.sh; else echo "no mayhem/test.sh"; fi

LABEL org.opencontainers.image.source="${REPO_URL}" \
      org.opencontainers.image.revision="${COMMIT}" \
      rlenv.tier="commit" \
      rlenv.source_date_epoch="${SOURCE_DATE_EPOCH}" \
      rlenv.user="mayhem"

USER mayhem
WORKDIR /mayhem
