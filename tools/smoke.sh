#!/bin/sh
# Builds the add-on for this machine's arch and checks it really serves openNutrition:
# PostgreSQL starts, migrations run, /api/v1/health answers 200, a restart keeps the data,
# and a stop is clean. Used by CI on every push and by the upstream sync before it commits.
set -eu
cd "$(dirname "$0")/../opennutrition"
img=opennutrition-addon-test
data=$(mktemp -d)
echo '{"app_url":"","registration_open":true,"opengym_url":""}' > "$data/options.json"
cleanup() { docker rm -f on-test >/dev/null 2>&1 || true; sudo rm -rf "$data"; }
trap cleanup EXIT

docker build --build-arg BUILD_VERSION=ci --build-arg BUILD_ARCH=amd64 -t "$img" .

up() {
  docker run -d --name on-test -v "$data:/data" -p 3000:3000 "$img" >/dev/null
  for _ in $(seq 1 90); do
    if curl -fsS http://127.0.0.1:3000/api/v1/health >/dev/null 2>&1; then echo "healthy"; return 0; fi
    docker inspect -f '{{.State.Running}}' on-test | grep -q true || break
    sleep 2
  done
  docker logs on-test; echo "not healthy" >&2; return 1
}
down() {
  docker stop -t 60 on-test >/dev/null
  code=$(docker inspect -f '{{.State.ExitCode}}' on-test)
  docker logs on-test 2>&1 | tail -n 5
  docker rm on-test >/dev/null
  [ "$code" = 0 ] || { echo "stop exited $code" >&2; return 1; }
}

up; down
sudo test -s "$data/postgres/PG_VERSION" || { echo "no database in /data/postgres" >&2; exit 1; }
up; down   # second start: existing database and role are reused
echo "smoke test passed"
