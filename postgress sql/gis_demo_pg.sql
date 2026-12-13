-- ===============================================================================
--  PUSTAK BHANDAR : MAPS WITH PostGIS
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  Every map example from Part 5 of the slides, in slide order (M1 to M6),
--  each as a question + the query.
--
--  NEEDS PostGIS. Easiest: the Docker setup in the docker folder (see
--  DOCKER_SETUP.md): PostgreSQL 15 + PostGIS, with Pustak Bhandar loaded.
--  Without Docker: Windows = Stack Builder > Spatial Extensions > PostGIS;
--  Mac = Postgres.app (PostGIS included).
--
--  HOW TO RUN
--    1. Load a FRESH copy first:  pustak_bhandar_pg.sql   (Docker: it is loaded already)
--    2. Then run this file top to bottom:
--         DBeaver: connect to localhost:5433 (Docker) or your own server, database
--                  pustak_bhandar, open this file, Execute SQL Script (Alt+X)
--         Docker : docker exec -it pustak-postgis psql -U postgres -d pustak_bhandar -f /demo/gis_demo_pg.sql
--  The outputs on the slides are what PostgreSQL 15 + PostGIS 3.7 printed when
--  the file was run this way. TWO statements FAIL ON PURPOSE (marked "ERROR on
--  purpose"): psql prints the error and carries on; DBeaver asks, choose "Skip".
--
--  M0 adds (it can be run again):
--    branch.location  geography(Point)   : where each of the 13 branches is
--    member.home      geography(Point)   : where each member lives (made up, near their city)
--    delivery_zone    geography(Polygon) : a simplified Kathmandu Ring Road
--  Coordinates are longitude, latitude (GPS degrees). Distances are straight
--  lines on the Earth, not road distances. Timings depend on your laptop.
-- ===============================================================================

-- ---------------------------------------------------------------------------
-- M0 · SETUP: add map data to Pustak Bhandar (safe to run again)
-- Needs PostGIS: the Docker setup already has it. Elsewhere: Stack Builder
-- (Windows) or Postgres.app (Mac) include it.
-- ---------------------------------------------------------------------------
CREATE EXTENSION IF NOT EXISTS postgis;

ALTER TABLE branch DROP COLUMN IF EXISTS location;
ALTER TABLE member DROP COLUMN IF EXISTS home;
DROP TABLE IF EXISTS delivery_zone;

-- 1. Where each branch is. geography(Point, 4326) = a point on the Earth,
--    given as longitude, latitude (GPS degrees). Distances come out in metres.
ALTER TABLE branch ADD COLUMN location geography(Point, 4326);

UPDATE branch b
SET    location = ST_MakePoint(v.lon, v.lat)::geography      -- x = longitude FIRST, y = latitude
FROM  (VALUES ('KTM-01', 85.3105, 27.7045),   -- New Road, Kathmandu
              ('KTM-02', 85.3123, 27.7152),   -- Thamel
              ('KTM-03', 85.3384, 27.6886),   -- Baneshwor
              ('LTP-01', 85.3172, 27.6781),   -- Pulchowk, Lalitpur
              ('BKT-01', 85.4290, 27.6634),   -- Suryabinayak, Bhaktapur
              ('PKR-01', 83.9580, 28.2108),   -- Lakeside, Pokhara
              ('BRT-01', 87.2800, 26.4530),   -- Main Road, Biratnagar
              ('DHR-01', 87.2837, 26.8128),   -- Bhanu Chowk, Dharan
              ('BTW-01', 83.4480, 27.6950),   -- Traffic Chowk, Butwal
              ('BRP-01', 84.4290, 27.6980),   -- Narayangadh, Bharatpur
              ('NPJ-01', 81.6170, 28.0570),   -- Dhamboji, Nepalgunj
              ('DHN-01', 80.5880, 28.6930),   -- Campus Road, Dhangadhi
              ('HTD-01', 85.0320, 27.4290))   -- Main Chowk, Hetauda
       AS v(code, lon, lat)
WHERE  b.branch_code = v.code;

-- 2. Where each member lives: a point near the centre of their city.
--    (Made up: md5() of the member id gives the same "random" spot every time.)
ALTER TABLE member ADD COLUMN home geography(Point, 4326);

UPDATE member m
SET    home = ST_MakePoint(
                c.lon + c.spread * (('x' || substr(md5('lon' || m.member_id), 1, 6))::bit(24)::int / 16777215.0
                                  + ('x' || substr(md5('lo2' || m.member_id), 1, 6))::bit(24)::int / 16777215.0 - 1),
                c.lat + c.spread * (('x' || substr(md5('lat' || m.member_id), 1, 6))::bit(24)::int / 16777215.0
                                  + ('x' || substr(md5('la2' || m.member_id), 1, 6))::bit(24)::int / 16777215.0 - 1)
              )::geography
FROM  (VALUES ('Kathmandu',  85.3200, 27.7100, 0.045), ('Lalitpur',   85.3240, 27.6680, 0.030),
              ('Bhaktapur',  85.4250, 27.6720, 0.025), ('Pokhara',    83.9800, 28.2150, 0.035),
              ('Biratnagar', 87.2718, 26.4560, 0.025), ('Dharan',     87.2830, 26.8120, 0.020),
              ('Butwal',     83.4484, 27.7006, 0.025), ('Bharatpur',  84.4333, 27.6833, 0.030),
              ('Nepalgunj',  81.6167, 28.0500, 0.020), ('Dhangadhi',  80.5935, 28.6940, 0.020),
              ('Hetauda',    85.0322, 27.4280, 0.020), ('Janakpur',   85.9263, 26.7288, 0.020),
              ('Birgunj',    84.8770, 27.0104, 0.020), ('Ilam',       87.9237, 26.9112, 0.015))
       AS c(city, lon, lat, spread)
WHERE  m.city = c.city;

-- 3. A delivery zone: inside Kathmandu's Ring Road delivery is free.
--    (A simplified Ring Road with 13 corners; the first corner is repeated to close it.)
CREATE TABLE delivery_zone (
  zone_id  INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name     VARCHAR(40)   NOT NULL,
  fee      NUMERIC(6,2)  NOT NULL,
  area     geography(Polygon, 4326) NOT NULL
);

INSERT INTO delivery_zone (name, fee, area) VALUES
('Inside Ring Road', 0, ST_GeogFromText('POLYGON((
   85.2815 27.6935, 85.2850 27.7080, 85.3000 27.7290, 85.3220 27.7380, 85.3360 27.7400,
   85.3485 27.7180, 85.3460 27.7070, 85.3470 27.6860, 85.3490 27.6780, 85.3320 27.6660,
   85.3250 27.6590, 85.3060 27.6670, 85.2960 27.6840, 85.2815 27.6935))'));


-- ===============================================================================
--  M1 · FIRST MAP QUERIES: POINTS AND DISTANCE
--  Question (owner): how far is the Lakeside branch from New Road?
-- ===============================================================================
SELECT location FROM branch WHERE branch_code = 'KTM-01';
--  0101000020E6100000...   psql shows the stored bytes; ask for text instead:

SELECT name,
       ST_AsText(location)      AS wkt,          -- POINT(longitude latitude)
       ST_X(location::geometry) AS lon,
       ST_Y(location::geometry) AS lat
FROM   branch
WHERE  branch_code IN ('KTM-01', 'PKR-01')
ORDER  BY branch_id;

-- the same two points, measured as geometry (flat, in degrees) and geography (Earth, in metres)
SELECT ST_Distance(a.location::geometry, b.location::geometry)       AS geometry_answer,
       ST_Distance(a.location, b.location)                           AS geography_answer,
       ROUND((ST_Distance(a.location, b.location) / 1000)::numeric, 1) AS km
FROM   branch a, branch b
WHERE  a.branch_code = 'KTM-01' AND b.branch_code = 'PKR-01';

-- ROUND(x, 1) needs numeric; ST_Distance gives double precision
SELECT ROUND(ST_Distance(a.location, b.location) / 1000, 1)          -- ERROR on purpose
FROM   branch a, branch b
WHERE  a.branch_code = 'KTM-01' AND b.branch_code = 'PKR-01';
--  ERROR:  function round(double precision, integer) does not exist

-- the classic mistake: latitude first. New Road "moves" to the Arctic Ocean.
SELECT ST_AsText(ST_MakePoint(27.7045, 85.3105)) AS swapped,
       ROUND((ST_Distance(ST_MakePoint(85.3105, 27.7045)::geography,
                          ST_MakePoint(27.7045, 85.3105)::geography) / 1000)::numeric) AS km_off;

-- mixing coordinate systems (SRIDs) is refused
SELECT ST_Distance(ST_SetSRID(ST_MakePoint(85.3105, 27.7045), 4326),
                   ST_SetSRID(ST_MakePoint(83.9580, 28.2108), 3857));         -- ERROR on purpose
--  ERROR:  ST_Distance: Operation on mixed SRID geometries (Point, 4326) != (Point, 3857)


-- ===============================================================================
--  M2 · STORE LOCATOR: THE 3 NEAREST BRANCHES
--  Question (customer in the app): I am at Kalanki Chowk (85.2815, 27.6935).
--  Which branches are nearest, and how far?
-- ===============================================================================
SELECT name, city,
       ROUND((ST_Distance(location, ST_MakePoint(85.2815, 27.6935)::geography) / 1000)::numeric, 2) AS km
FROM   branch
ORDER  BY location <-> ST_MakePoint(85.2815, 27.6935)::geography   -- <-> = distance, for ORDER BY
LIMIT  3;


-- ===============================================================================
--  M3 · WHO LIVES NEARBY? ST_DWithin AND A GiST INDEX
--  Question (marketing): an author is signing books at Thamel. Send an SMS to
--  members who live within 2 km. How many, and who is closest?
-- ===============================================================================
SELECT COUNT(*) AS members_within_2km
FROM   member m
JOIN   branch br ON br.name = 'Thamel'
WHERE  ST_DWithin(m.home, br.location, 2000);              -- 2000 metres

SELECT m.full_name, m.tier,
       ROUND(ST_Distance(m.home, br.location)::numeric) AS metres
FROM   member m
JOIN   branch br ON br.name = 'Thamel'
WHERE  ST_DWithin(m.home, br.location, 2000)
ORDER  BY metres
LIMIT  5;

-- speed: before and after a spatial (GiST) index
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM member m JOIN branch br ON br.name = 'Thamel'
WHERE  ST_DWithin(m.home, br.location, 2000);                                  -- Seq Scan

CREATE INDEX gix_member_home ON member USING gist (home);
ANALYZE member;

EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM member m JOIN branch br ON br.name = 'Thamel'
WHERE  ST_DWithin(m.home, br.location, 2000);                                  -- Index Scan

-- the same question written with ST_Distance cannot use the index
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM member m JOIN branch br ON br.name = 'Thamel'
WHERE  ST_Distance(m.home, br.location) < 2000;                                -- Seq Scan again


-- ===============================================================================
--  M4 · A DELIVERY ZONE: POINT IN POLYGON
--  Question (online shop): delivery is free inside the Ring Road and Rs 100
--  outside. How many 2026 online orders from the valley fell in each zone?
-- ===============================================================================
SELECT name, fee,
       ROUND((ST_Area(area) / 1000000)::numeric, 1)  AS area_km2,
       ROUND((ST_Perimeter(area) / 1000)::numeric, 1) AS perimeter_km
FROM   delivery_zone;

SELECT CASE WHEN ST_Covers(z.area, m.home) THEN 'inside Ring Road: free'
            ELSE 'outside: Rs 100' END AS delivery,
       COUNT(*) AS online_orders
FROM   book_order o
JOIN   member m ON m.member_id = o.member_id
CROSS  JOIN delivery_zone z
WHERE  o.channel = 'ONLINE'
  AND  o.ordered_at >= '2026-01-01'
  AND  m.city IN ('Kathmandu', 'Lalitpur', 'Bhaktapur')
GROUP  BY 1
ORDER  BY 1;

SELECT br.name, ST_Covers(z.area, br.location) AS inside_ring_road
FROM   branch br CROSS JOIN delivery_zone z
WHERE  br.city IN ('Kathmandu', 'Lalitpur', 'Bhaktapur')
ORDER  BY br.branch_id;


-- ===============================================================================
--  M5 · DISPATCH, AND WHERE TO OPEN NEXT: THE NEAREST BRANCH FOR EACH ROW
-- ===============================================================================
-- Question (dispatch desk): for each PENDING online order, which branch is
-- nearest to the customer's home?
SELECT o.order_id, m.full_name, m.city, nb.name AS nearest_branch, nb.km
FROM   book_order o
JOIN   member m ON m.member_id = o.member_id
CROSS  JOIN LATERAL (                       -- runs once for EACH order row
         SELECT br.name,
                ROUND((ST_Distance(br.location, m.home) / 1000)::numeric, 1) AS km
         FROM   branch br
         ORDER  BY br.location <-> m.home
         LIMIT  1
       ) nb
WHERE  o.channel = 'ONLINE' AND o.status = 'PENDING'
ORDER  BY nb.km DESC;

-- Question (owner): in which cities do members live far from every branch?
SELECT m.city, COUNT(*) AS members, nb.name AS nearest_branch,
       ROUND(AVG(nb.km)::numeric) AS avg_km
FROM   member m
CROSS  JOIN LATERAL (
         SELECT br.name, ST_Distance(br.location, m.home) / 1000 AS km
         FROM   branch br
         ORDER  BY br.location <-> m.home
         LIMIT  1
       ) nb
GROUP  BY m.city, nb.name
HAVING AVG(nb.km) > 20
ORDER  BY avg_km DESC;

-- Question (owner): were 2026 online orders sent from the nearest branch?
SELECT CASE WHEN o.branch_id = nb.branch_id THEN 'nearest branch' ELSE 'another branch' END AS sent_from,
       COUNT(*) AS orders,
       ROUND(AVG(ST_Distance(br.location, m.home) / 1000)::numeric, 1) AS avg_km
FROM   book_order o
JOIN   member m  ON m.member_id  = o.member_id
JOIN   branch br ON br.branch_id = o.branch_id
CROSS  JOIN LATERAL (SELECT b2.branch_id FROM branch b2
                     ORDER BY b2.location <-> m.home LIMIT 1) nb
WHERE  o.channel = 'ONLINE' AND o.status = 'COMPLETED' AND o.ordered_at >= '2026-01-01'
GROUP  BY 1
ORDER  BY 1;


-- ===============================================================================
--  M6 · GeoJSON FOR THE WEBSITE MAP (JSON + PostGIS together)
--  Question (web team): the "find a branch" map (Leaflet, Google Maps, Mapbox)
--  needs the Kathmandu branches as GeoJSON.
-- ===============================================================================
SELECT ST_AsGeoJSON(location) AS one_point FROM branch WHERE branch_code = 'KTM-02';

SELECT jsonb_pretty(jsonb_build_object(
         'type',     'FeatureCollection',
         'features', jsonb_agg(jsonb_build_object(
             'type',       'Feature',
             'geometry',   ST_AsGeoJSON(location)::jsonb,
             'properties', jsonb_build_object('code', branch_code, 'name', name))
           ORDER BY branch_id))) AS geojson
FROM   branch
WHERE  city = 'Kathmandu';
-- Paste the result into geojson.io to see the three pins on a map.

SELECT ST_AsGeoJSON(area, 4) AS ring_road FROM delivery_zone;
