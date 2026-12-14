#!/bin/sh
# Starts PostgreSQL (data in /data/postgres) and then openNutrition, both as unprivileged users.
# A stop (SIGTERM) stops openNutrition first, then PostgreSQL cleanly.
set -eu

PG_BIN=/usr/lib/postgresql/17/bin
PGDATA=/data/postgres
SOCK=/run/postgresql
OPTIONS=/data/options.json

as() { u=$1; shift; setpriv --reuid="$u" --regid="$u" --init-groups "$@"; }
# For servers started with &: setpriv execs, so $! is the server itself (a backgrounded
# shell function would make $! a subshell that never passes signals on).
SETPRIV_PG="setpriv --reuid=postgres --regid=postgres --init-groups"
SETPRIV_APP="setpriv --reuid=app --regid=app --init-groups"
opt() { node -e 'const o=require(process.argv[1]);const v=o[process.argv[2]];process.stdout.write(v==null?"":String(v))' "$OPTIONS" "$1"; }
log() { echo "[opennutrition] $*"; }

# PostgreSQL and the app run as their own users and must be able to pass through /data.
chmod 0711 /data
mkdir -p /data/uploads "$SOCK"
chown app:app /data/uploads
chown postgres:postgres "$SOCK"

# The database password never leaves /data (root only) and the app's environment.
if [ ! -s /data/db-password ]; then
  (umask 077; head -c 24 /dev/urandom | od -An -tx1 | tr -d ' \n' > /data/db-password)
fi
DB_PASSWORD=$(cat /data/db-password)

if [ ! -s "$PGDATA/PG_VERSION" ]; then
  log "first start: creating the database in $PGDATA"
  install -d -o postgres -g postgres -m 700 "$PGDATA"
  as postgres "$PG_BIN/initdb" -D "$PGDATA" -U postgres -E UTF8 --locale=C.UTF-8 \
    --auth-local=peer --auth-host=scram-sha-256 >/dev/null
fi

$SETPRIV_PG "$PG_BIN/postgres" -D "$PGDATA" -c listen_addresses=127.0.0.1 \
  -c unix_socket_directories="$SOCK" -c shared_buffers=64MB &
PG=$!
APP=
# Waits up to $2 seconds for pid $1 to end; true if it did.
gone() { n=0; while kill -0 "$1" 2>/dev/null; do n=$((n + 1)); [ "$n" -le "$(($2 * 5))" ] || return 1; sleep 0.2; done; }
stop() {
  log "stopping"
  if [ -n "$APP" ]; then
    kill -TERM "$APP" 2>/dev/null || true
    gone "$APP" 20 || { log "openNutrition did not stop in 20 s, killing it"; kill -KILL "$APP" 2>/dev/null || true; }
  fi
  kill -INT "$PG" 2>/dev/null || true
  gone "$PG" 25 || log "PostgreSQL still stopping"
  log "stopped"
  exit 0
}
trap stop TERM INT

i=0
until as postgres "$PG_BIN/pg_isready" -q -h "$SOCK"; do
  kill -0 "$PG" 2>/dev/null || { log "PostgreSQL did not start"; exit 1; }
  i=$((i + 1)); [ "$i" -lt 60 ] || { log "PostgreSQL not ready after 60 s"; kill -INT "$PG"; exit 1; }
  sleep 1
done

psql() { as postgres "$PG_BIN/psql" -h "$SOCK" -U postgres -v ON_ERROR_STOP=1 -qtA "$@"; }
[ "$(psql -c "SELECT 1 FROM pg_roles WHERE rolname='opennutrition'")" = 1 ] \
  || psql -c "CREATE ROLE opennutrition LOGIN PASSWORD '$DB_PASSWORD'"
[ "$(psql -c "SELECT 1 FROM pg_database WHERE datname='opennutrition'")" = 1 ] \
  || psql -c "CREATE DATABASE opennutrition OWNER opennutrition"

APP_URL=$(opt app_url)
[ -n "$APP_URL" ] || APP_URL=http://homeassistant.local:3010
REGISTRATION_OPEN=$(opt registration_open)
OPENGYM_URL=$(opt opengym_url)
log "starting openNutrition at $APP_URL"

cd /app
$SETPRIV_APP env \
  DATABASE_URL="postgres://opennutrition:${DB_PASSWORD}@127.0.0.1:5432/opennutrition" \
  APP_URL="$APP_URL" \
  REGISTRATION_OPEN="${REGISTRATION_OPEN:-true}" \
  OPENGYM_URL="$OPENGYM_URL" \
  UPLOAD_DIR=/data/uploads \
  OFF_USER_AGENT="openNutrition-HomeAssistant-addon (self-hosted, home use)" \
  node server.js &
APP=$!

rc=0
wait "$APP" || rc=$?
log "openNutrition exited ($rc), stopping PostgreSQL"
kill -INT "$PG" 2>/dev/null || true
wait "$PG" 2>/dev/null || true
exit "$rc"
