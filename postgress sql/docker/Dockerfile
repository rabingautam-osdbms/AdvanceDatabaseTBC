# PostgreSQL 15 + PostGIS 3, with the Pustak Bhandar database loaded on first start.
#
# The same file builds on every student laptop:
#   - Mac with an Apple chip (M1, M2, M3, M4)  -> linux/arm64
#   - Mac with an Intel chip                   -> linux/amd64
#   - Windows PC (Docker Desktop + WSL 2)      -> linux/amd64
# Docker picks the right one by itself. Do not build it on its own:
# run "docker compose up -d --build" in this folder (see DOCKER_SETUP.md).

FROM postgres:15-bookworm

# PostGIS for PostgreSQL 15, from the PostgreSQL apt repository that the
# official postgres image already uses.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        postgresql-15-postgis-3 \
        postgresql-15-postgis-3-scripts \
 && rm -rf /var/lib/apt/lists/*

# Scripts in /docker-entrypoint-initdb.d run once, in name order, the first
# time the container starts with an empty data volume.
COPY docker/01_postgis.sql /docker-entrypoint-initdb.d/01_postgis.sql
COPY pustak_bhandar_pg.sql /docker-entrypoint-initdb.d/02_pustak_bhandar_pg.sql

# The lecture's SQL files, for psql users:
#   docker exec -it pustak-postgis psql -U postgres -d pustak_bhandar -f /demo/gis_demo_pg.sql
COPY objects_demo_pg.sql json_demo_pg.sql gis_demo_pg.sql pustak_bhandar_answers.sql /demo/
