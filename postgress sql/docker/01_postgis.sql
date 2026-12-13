-- Runs once, before pustak_bhandar_pg.sql, the first time the container starts.
-- Turns on PostGIS in the pustak_bhandar database.
CREATE EXTENSION IF NOT EXISTS postgis;
