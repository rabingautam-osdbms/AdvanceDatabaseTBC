-- Khaja Express · load data/orders.csv into PostgreSQL
-- Start psql from the mongodb folder:
--   psql -U postgres -d khaja_express
-- \copy reads the file from YOUR computer, so no superuser rights are needed.
-- Blank cells become NULL; the +05:45 offset is dropped because ordered_at is
-- a TIMESTAMP without time zone, so Nepal local time is kept.

\copy orders FROM 'data/orders.csv' WITH (FORMAT csv, HEADER true)

SELECT COUNT(*) AS orders FROM orders;   -- 100000
