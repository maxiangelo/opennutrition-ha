# openNutrition Home Assistant add-on, built on the device by the Supervisor.
# The official app image plus PostgreSQL in the same container, so one add-on is the whole server.
# The Upstream sync workflow moves the tag in the FROM line (and config.yaml's version) on each
# upstream release. shortcut: pinned by tag, not digest; pin the digest if upstream ever retags.
FROM ghcr.io/duartesantos8/opennutrition:0.3.3

USER root

# PostgreSQL from the PostgreSQL project's own apt repository, so the major version (and with it
# the on-disk format in /data/postgres) stays 17 even if upstream changes its Debian base.
# createcluster.conf: no default cluster in the image; run.sh makes ours in /data.
ARG PG_MAJOR=17
RUN set -eu; \
    . /etc/os-release; \
    mkdir -p /etc/postgresql-common; \
    echo "create_main_cluster = false" > /etc/postgresql-common/createcluster.conf; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl; \
    install -d /usr/share/postgresql-common/pgdg; \
    curl -fsSL https://www.postgresql.org/media/keys/ACCC4CF8.asc -o /usr/share/postgresql-common/pgdg/apt.postgresql.org.asc; \
    echo "deb [signed-by=/usr/share/postgresql-common/pgdg/apt.postgresql.org.asc] https://apt.postgresql.org/pub/repos/apt ${VERSION_CODENAME}-pgdg main" > /etc/apt/sources.list.d/pgdg.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends "postgresql-${PG_MAJOR}"; \
    apt-get purge -y curl; \
    apt-get autoremove -y; \
    rm -rf /var/lib/apt/lists/*; \
    test -x "/usr/lib/postgresql/${PG_MAJOR}/bin/postgres"

ARG BUILD_VERSION=dev
ARG BUILD_ARCH
LABEL io.hass.version="${BUILD_VERSION}" io.hass.type="addon" io.hass.arch="${BUILD_ARCH}"

COPY run.sh /run.sh
RUN chmod 0755 /run.sh

# Starts as root (to own /data and start PostgreSQL), runs both servers as their own users.
ENTRYPOINT ["/run.sh"]
CMD []
