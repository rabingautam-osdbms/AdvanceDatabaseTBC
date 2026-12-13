-- ===============================================================================
--  PUSTAK BHANDAR : JSON AND JSONB
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  Every JSON example from Part 5 of the slides, in slide order (J1 to J8),
--  each as a question + the query. Works on any PostgreSQL 12 or newer; no
--  extension needed.
--
--  HOW TO RUN
--    1. Load a FRESH copy first:  pustak_bhandar_pg.sql   (it resets everything)
--    2. Then run this file top to bottom:
--         psql   : \i path/to/json_demo_pg.sql
--         DBeaver: open it in a SQL editor on pustak_bhandar, Execute SQL Script (Alt+X)
--         Docker : docker exec -it pustak-postgis psql -U postgres -d pustak_bhandar -f /demo/json_demo_pg.sql
--  The outputs on the slides are what PostgreSQL printed when the file was run
--  this way. SIX statements FAIL ON PURPOSE (marked "ERROR on purpose"):
--  psql prints the error and carries on; DBeaver asks, choose "Skip".
--
--  J0 adds two things to the database (it can be run again):
--    book.details      JSONB : extra facts for the website; each book has its own keys
--    gateway_log             : 8,630 replies from the payment gateways, stored twice:
--                              raw (json, exactly as received) and body (jsonb)
--  Gateway names are real Nepali payment services; the reply format, ids and
--  fees are made up. Timings (EXPLAIN ANALYZE) depend on your laptop: compare
--  json with jsonb, not the exact milliseconds.
-- ===============================================================================

-- ---------------------------------------------------------------------------
-- J0 · SETUP: add JSON data to Pustak Bhandar (safe to run again)
-- ---------------------------------------------------------------------------
ALTER TABLE book DROP COLUMN IF EXISTS details;
DROP TABLE IF EXISTS gateway_log;

-- 1. book.details: extra facts for the website. Each book has its own keys:
--    only some books have an ebook or an audiobook, so a fixed column for each
--    would be NULL most of the time.
ALTER TABLE book ADD COLUMN details JSONB;

WITH sold AS (
  SELECT l.book_id, SUM(l.qty) AS copies
  FROM   order_line l JOIN book_order o ON o.order_id = l.order_id
  WHERE  o.status = 'COMPLETED'
  GROUP  BY l.book_id
)
UPDATE book b
SET    details = jsonb_strip_nulls(jsonb_build_object(
         'cover',     CASE WHEN b.book_id % 7 = 0 THEN 'hardcover' ELSE 'paperback' END,
         'weight_g',  round(b.pages * 1.1 + CASE WHEN b.book_id % 7 = 0 THEN 190 ELSE 40 END),
         'size_cm',   CASE WHEN g.name = 'Children' THEN jsonb_build_object('h', 25.0, 'w', 25.0)
                           WHEN b.book_id % 7 = 0  THEN jsonb_build_object('h', 23.4, 'w', 15.6)
                           ELSE                         jsonb_build_object('h', 21.6, 'w', 14.0) END,
         'tags',      (SELECT jsonb_agg(t ORDER BY n) FROM (VALUES
                          (1, lower(replace(g.name, ' ', '-'))),
                          (2, lower(b.language)),
                          (3, CASE WHEN a.country = 'Nepal' THEN 'nepali-author' END),
                          (4, CASE WHEN s.copies >= 400 THEN 'bestseller' END),
                          (5, CASE WHEN b.published_year >= 2025 THEN 'new' END)) v(n, t)
                       WHERE t IS NOT NULL),
         'ebook',     CASE WHEN b.book_id % 3 = 0 THEN
                        jsonb_build_object('file_mb', round(b.pages * 0.012, 1), 'drm', b.book_id % 2 = 0) END,
         'audiobook', CASE WHEN b.book_id % 10 = 4 THEN
                        jsonb_build_object('narrator', st.full_name, 'minutes', round(b.pages * 1.6)) END
       ))
FROM   genre g, author a, staff st, book b2
LEFT   JOIN sold s ON s.book_id = b2.book_id
WHERE  b2.book_id = b.book_id
  AND  g.genre_id = b.genre_id
  AND  a.author_id = b.author_id
  AND  st.staff_id = 1 + b.book_id % 75;

-- 2. gateway_log: every reply the payment gateways sent for a non-cash payment.
--    raw  JSON  = the text exactly as it arrived (kept for audits)
--    body JSONB = the same reply, ready to query
--    (Gateway names are real Nepali services; the reply format, ids and fees are made up.)
CREATE TABLE gateway_log (
  log_id       INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  payment_id   INT       NOT NULL REFERENCES payment (payment_id),
  received_at  TIMESTAMP NOT NULL,
  raw          JSON      NOT NULL,
  body         JSONB     NOT NULL
);

INSERT INTO gateway_log (payment_id, received_at, raw, body)
SELECT payment_id, paid_at + interval '3 seconds', reply::json, reply::jsonb
FROM (
  SELECT p.payment_id, p.paid_at,
         format('{"txn_id":"%s","gateway":"%s","status":"%s","amount_paisa":%s,"fee_paisa":%s,"payer":%s,"paid_at":"%s"}',
           CASE p.method WHEN 'KHALTI' THEN 'KH' WHEN 'ESEWA' THEN 'ES' WHEN 'FONEPAY' THEN 'FP' ELSE 'CD' END
             || '-' || (7000000 + p.payment_id * 37),
           lower(p.method::text),
           CASE WHEN p.payment_id % 113 = 0 THEN 'Refunded' ELSE 'Completed' END,
           CASE p.payment_id WHEN 12829 THEN 234000 WHEN 13036 THEN 55000 WHEN 13234 THEN 113000  -- 3 planted mistakes
                ELSE round(p.amount * 100) END,
           round(p.amount * 100 * CASE p.method WHEN 'CARD' THEN 0.025 WHEN 'KHALTI' THEN 0.02
                                                WHEN 'ESEWA' THEN 0.015 ELSE 0.01 END),
           CASE WHEN p.method = 'CARD'
                THEN format('{"card":"%s","last4":"%s"}', CASE WHEN p.payment_id % 3 = 0 THEN 'MASTERCARD' ELSE 'VISA' END,
                            lpad(((p.payment_id * 7919) % 10000)::text, 4, '0'))
                ELSE format('{"name":%s,"mobile":"98XXXXXX%s"}', to_json(COALESCE(m.full_name, 'Walk-in customer'))::text,
                            lpad((p.payment_id % 100)::text, 2, '0')) END,
           to_char(p.paid_at, 'YYYY-MM-DD"T"HH24:MI:SS"+05:45"')) AS reply
  FROM   payment p
  JOIN   book_order o ON o.order_id = p.order_id
  LEFT   JOIN member m ON m.member_id = o.member_id
  WHERE  p.method <> 'CASH'
) r
ORDER  BY payment_id;


-- ===============================================================================
--  J1 · JSON vs JSONB: SAME TEXT IN, DIFFERENT VALUE OUT
--  Question (website team): we send the same product JSON, with a key typed
--  twice by mistake, to a json and a jsonb column. What does each one keep?
-- ===============================================================================
SELECT '{"title": "Walking Lumbini",  "price": 1110, "price": 990}'::json  AS as_json,
       '{"title": "Walking Lumbini",  "price": 1110, "price": 990}'::jsonb AS as_jsonb;
--  as_json  : {"title": "Walking Lumbini",  "price": 1110, "price": 990}   (as typed)
--  as_jsonb : {"price": 990, "title": "Walking Lumbini"}                  (parsed)

SELECT '{"a": 1, "b": 2}'::jsonb = '{"b": 2, "a": 1}'::jsonb AS same_jsonb;   -- t
SELECT '{"a": 1, "b": 2}'::json  = '{"b": 2, "a": 1}'::json  AS same_json;    -- ERROR on purpose
--  ERROR:  operator does not exist: json = json


-- ===============================================================================
--  J2 · READ INSIDE A JSON VALUE: ->  ->>  #>>
--  Question (website team): the book page shows the cover, the first tag and
--  the height. How do we read them from book.details?
-- ===============================================================================
SELECT jsonb_pretty(details) FROM book WHERE title = 'Walking Lumbini';

SELECT details -> 'cover'         AS arrow,         -- "paperback"  (jsonb, keeps the quotes)
       details ->> 'cover'        AS double_arrow,  -- paperback    (text)
       details -> 'tags' -> 0     AS first_tag,     -- "travel"     (arrays start at 0)
       details #>> '{size_cm,h}'  AS height_cm,     -- 21.6         (a path, as text)
       details -> 'audiobook'     AS audiobook      -- NULL: this book has no such key
FROM   book
WHERE  title = 'Walking Lumbini';

-- ->> gives TEXT. To do sums, cast it, inside brackets:
SELECT details ->> 'weight_g' + 50 FROM book WHERE title = 'Walking Lumbini';   -- ERROR on purpose
--  ERROR:  invalid input syntax for type integer: "weight_g"   (+ runs before ->>)
SELECT (details ->> 'weight_g')::int + 50 AS parcel_g FROM book WHERE title = 'Walking Lumbini';  -- 265

-- keys are case-sensitive: a wrong key gives NULL, not an error
SELECT details -> 'Cover' AS wrong_case FROM book WHERE title = 'Walking Lumbini';   -- NULL


-- ===============================================================================
--  J3 · SEARCH INSIDE JSON: @> (contains) and ? (has key)
-- ===============================================================================
-- Question (sales assistant): a customer wants a NEPALI TRAVEL book with a
-- DRM-free ebook. What do we have?
SELECT title, price, details #>> '{ebook,file_mb}' AS file_mb
FROM   book
WHERE  details @> '{"tags": ["travel", "nepali"], "ebook": {"drm": false}}'
ORDER  BY title;

-- Question (customer): an audiobook for the 7-hour bus ride from Kathmandu to
-- Pokhara: between 5 and 7 hours long.
SELECT title,
       details #>> '{audiobook,narrator}'       AS narrator,
       (details #>> '{audiobook,minutes}')::int AS minutes
FROM   book
WHERE  details ? 'audiobook'
  AND  (details #>> '{audiobook,minutes}')::int BETWEEN 300 AND 420
ORDER  BY minutes DESC;

-- Question (website team): the tag cloud. Which tags are used most?
SELECT tag, COUNT(*) AS books
FROM   book, jsonb_array_elements_text(details -> 'tags') AS tag   -- one row per tag
GROUP  BY tag
ORDER  BY books DESC, tag
LIMIT  6;


-- ===============================================================================
--  J4 · REAL JOB: RECONCILE THE PAYMENT GATEWAYS
--  Question (accounts): every night we compare the gateways' replies with our
--  own payment table. What does not match?
-- ===============================================================================
SELECT log_id, payment_id, raw FROM gateway_log WHERE payment_id = 12829;

-- a) amounts that differ
SELECT g.payment_id,
       g.body ->> 'gateway'                               AS gateway,
       g.body ->> 'txn_id'                                AS txn_id,
       p.amount                                           AS our_amount,
       ROUND((g.body ->> 'amount_paisa')::numeric / 100, 2) AS gateway_amount
FROM   gateway_log g
JOIN   payment p ON p.payment_id = g.payment_id
WHERE  (g.body ->> 'amount_paisa')::numeric <> p.amount * 100
ORDER  BY g.payment_id;

-- b) refunded by the gateway, but still COMPLETED here
SELECT COUNT(*) AS refunded_but_completed, SUM(p.amount) AS money_at_risk
FROM   gateway_log g
JOIN   payment p    ON p.payment_id = g.payment_id
JOIN   book_order o ON o.order_id   = p.order_id
WHERE  g.body @> '{"status": "Refunded"}'
  AND  o.status = 'COMPLETED';

-- c) what each gateway charged us in November 2026
SELECT body ->> 'gateway' AS gateway,
       COUNT(*)           AS payments,
       ROUND(SUM((body ->> 'fee_paisa')::numeric) / 100, 2) AS fees_rs
FROM   gateway_log
WHERE  received_at >= '2026-11-01' AND received_at < '2026-12-01'
GROUP  BY body ->> 'gateway'
ORDER  BY fees_rs DESC;


-- ===============================================================================
--  J5 · json vs jsonb: FOUR TESTS ON THE SAME 8,630 REPLIES
--  gateway_log.raw (json) and gateway_log.body (jsonb) hold the same replies.
-- ===============================================================================
-- Test 1 · disk space
SELECT pg_size_pretty(SUM(pg_column_size(raw)))  AS json_size,
       pg_size_pretty(SUM(pg_column_size(body))) AS jsonb_size,
       ROUND(AVG(pg_column_size(raw)))  AS json_avg_bytes,
       ROUND(AVG(pg_column_size(body))) AS jsonb_avg_bytes
FROM   gateway_log;

-- Test 2 · speed: read one key from every row (run each twice; look at Execution Time)
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON) SELECT SUM((raw  ->> 'fee_paisa')::int) FROM gateway_log;
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON) SELECT SUM((body ->> 'fee_paisa')::int) FROM gateway_log;

-- Test 3 · operators: json has no @> and no = (so no DISTINCT or GROUP BY on it)
SELECT COUNT(*) FROM gateway_log WHERE raw @> '{"status": "Refunded"}';   -- ERROR on purpose
--  ERROR:  operator does not exist: json @> unknown
SELECT DISTINCT raw -> 'payer' FROM gateway_log;                          -- ERROR on purpose
--  ERROR:  could not identify an equality operator for type json

-- Test 4 · index: only jsonb can have a GIN index
CREATE INDEX gix_gateway_raw ON gateway_log USING gin (raw);              -- ERROR on purpose
--  ERROR:  data type json has no default operator class for access method "gin"


-- ===============================================================================
--  J6 · INDEX A JSONB COLUMN: THREE CHOICES
--  Question (IT team): the refund check runs every few minutes. Make it fast.
-- ===============================================================================
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM gateway_log WHERE body @> '{"status": "Refunded"}';   -- Seq Scan

CREATE INDEX gix_gateway_body ON gateway_log USING gin (body);              -- 1. every key and value
ANALYZE gateway_log;
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM gateway_log WHERE body @> '{"status": "Refunded"}';   -- Bitmap Index Scan

-- the GIN index serves @> ? ?| ?& , but NOT ->> ... = ...
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM gateway_log WHERE body ->> 'status' = 'Refunded';      -- still Seq Scan

CREATE INDEX gix_gateway_body_path ON gateway_log USING gin (body jsonb_path_ops);  -- 2. only @>
CREATE INDEX ix_gateway_status     ON gateway_log ((body ->> 'status'));            -- 3. one key
ANALYZE gateway_log;
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT COUNT(*) FROM gateway_log WHERE body ->> 'status' = 'Refunded';      -- Index Scan on ix_gateway_status

SELECT indexrelid::regclass AS index_name,
       pg_size_pretty(pg_relation_size(indexrelid)) AS size
FROM   pg_index
WHERE  indrelid = 'gateway_log'::regclass
ORDER  BY pg_relation_size(indexrelid) DESC;


-- ===============================================================================
--  J7 · CHANGE PART OF A JSONB VALUE
--  Question (shop manager): Walking Lumbini has a new, heavier printing, the
--  ebook is withdrawn and the author signed 25 copies. Update the details.
--  (Inside BEGIN ... ROLLBACK, so the book keeps its details afterwards.)
-- ===============================================================================
-- careful with operator order: - runs before ||, so this subtracts from a quoted text
SELECT details || '{"signed_copies": 25}' - 'ebook' FROM book WHERE title = 'Walking Lumbini';  -- ERROR on purpose
--  ERROR:  operator is not unique: unknown - unknown

BEGIN;
UPDATE book
SET    details = jsonb_set(details, '{weight_g}', '230')    -- 1. change a value
                 - 'ebook'                                  -- 2. remove a key
                 || '{"signed_copies": 25}'                 -- 3. add a key
WHERE  title = 'Walking Lumbini'
RETURNING details;

-- add an item to the tags array
UPDATE book
SET    details = jsonb_set(details, '{tags}', (details -> 'tags') || '"signed"')
WHERE  title = 'Walking Lumbini'
RETURNING details -> 'tags' AS tags;

-- careful: jsonb_set on a path that does not exist changes NOTHING, silently
UPDATE book
SET    details = jsonb_set(details, '{audiobook,minutes}', '300')
WHERE  title = 'Walking Lumbini'
RETURNING details ? 'audiobook' AS has_audiobook;                 -- f
ROLLBACK;


-- ===============================================================================
--  J8 · JSON IN, JSON OUT
-- ===============================================================================
-- Question (buyer): a supplier e-mails next month's prices as JSON. Which of
-- our books change, and is any ISBN unknown to us?
SELECT f.isbn, b.title, b.price AS our_price, f.new_price,
       f.new_price - b.price AS change
FROM   jsonb_to_recordset('[
         {"isbn": "9789937131487", "new_price": 1150},
         {"isbn": "9781557311281", "new_price": 615},
         {"isbn": "9781898461507", "new_price": 990},
         {"isbn": "9789937000000", "new_price": 450}
       ]') AS f(isbn CHAR(13), new_price NUMERIC(8,2))
LEFT   JOIN book b ON b.isbn = f.isbn
ORDER  BY change DESC NULLS LAST;

-- Question (mobile app team): send Lakeside's 3 best-sellers of 2026 as ONE
-- JSON document, so the app does not need SQL.
SELECT jsonb_pretty(jsonb_build_object(
         'branch',    'Lakeside',
         'top_books', jsonb_agg(jsonb_build_object('title', title, 'sold', sold)
                                ORDER BY sold DESC)
       )) AS app_json
FROM (
  SELECT b.title, SUM(l.qty) AS sold
  FROM   order_line l
  JOIN   book_order o ON o.order_id   = l.order_id
  JOIN   book b       ON b.book_id    = l.book_id
  JOIN   branch br    ON br.branch_id = o.branch_id
  WHERE  br.name = 'Lakeside' AND o.status = 'COMPLETED' AND o.ordered_at >= '2026-01-01'
  GROUP  BY b.title
  ORDER  BY sold DESC
  LIMIT  3
) t;

-- one whole row as JSON
SELECT row_to_json(b) AS row_json
FROM  (SELECT book_id, title, price FROM book WHERE title = 'Walking Lumbini') b;
