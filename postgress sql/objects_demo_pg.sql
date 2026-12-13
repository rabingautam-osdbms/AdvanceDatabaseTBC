-- ===============================================================================
--  PUSTAK BHANDAR : VIEWS, MATERIALIZED VIEWS, FUNCTIONS, PROCEDURES, TRIGGERS
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  Every example from Part 4 of the slides, in slide order, as question + answer,
--  plus the answers to the four "Your turn" tasks at the end.
--
--  HOW TO RUN (PostgreSQL 15 or newer)
--    1. Load a FRESH copy first:  pustak_bhandar_pg.sql   (it resets everything)
--    2. Then run this file top to bottom:
--         psql   : \i path/to/objects_demo_pg.sql
--         DBeaver: open it in a SQL editor on pustak_bhandar, Execute SQL Script (Alt+X)
--  The outputs on the slides are what PostgreSQL printed when the file was run
--  this way. EIGHT statements FAIL ON PURPOSE (marked "ERROR on purpose"):
--  psql prints the error and carries on; DBeaver asks, choose "Skip".
--  In DBeaver keep AUTO-COMMIT on (the default) for this file: in manual-commit
--  mode one error makes PostgreSQL ignore everything until you ROLLBACK.
--  Tip for DBeaver: to run one CREATE FUNCTION / PROCEDURE block on its own,
--  select the whole block (from CREATE down to $$;) and press Ctrl+Enter.
--
--  This file CHANGES data (new orders, stock moves, price changes). Before the
--  Part 6 practice questions, run pustak_bhandar_pg.sql again to reset.
--  Timings (EXPLAIN ANALYZE, \timing) depend on your laptop: compare the
--  RATIO between view and materialized view, not the exact milliseconds.
-- ===============================================================================

-- start clean: drop the objects this file creates. (This does NOT reset the
-- data: for that, run pustak_bhandar_pg.sql again.)
DROP MATERIALIZED VIEW IF EXISTS mv_monthly_sales, mv_book_sales;
DROP VIEW  IF EXISTS v_branch_stock, v_staff_directory, v_monthly_sales, v_sold_out, v_book_prices;
DROP TABLE IF EXISTS book_price_log;
DROP TRIGGER IF EXISTS trg_book_price_audit  ON book;
DROP TRIGGER IF EXISTS trg_sell_from_stock   ON order_line;
DROP TRIGGER IF EXISTS trg_award_points      ON book_order;


-- ===============================================================================
--  PART A · READ A QUERY BEFORE YOU WRITE ONE
-- ===============================================================================

-- A1. Question: which 5 branches earned the most in November 2026?
SELECT br.name AS branch, SUM(l.qty * l.unit_price) AS revenue
FROM   book_order o
JOIN   order_line l ON l.order_id  = o.order_id
JOIN   branch br    ON br.branch_id = o.branch_id
WHERE  o.status = 'COMPLETED'
  AND  o.ordered_at >= '2026-11-01' AND o.ordered_at < '2026-12-01'
GROUP  BY br.name
ORDER  BY revenue DESC
LIMIT  5;

-- A1 step by step: how many rows survive each clause (PostgreSQL's order of work)
SELECT COUNT(*) AS step1_from FROM book_order;                                  -- FROM
SELECT COUNT(*) AS step2_join FROM book_order o
JOIN   order_line l ON l.order_id = o.order_id;                                 -- JOIN
SELECT COUNT(*) AS step3_where FROM book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
  AND  o.ordered_at >= '2026-11-01' AND o.ordered_at < '2026-12-01';            -- WHERE
SELECT COUNT(DISTINCT o.branch_id) AS step4_groups FROM book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
  AND  o.ordered_at >= '2026-11-01' AND o.ordered_at < '2026-12-01';            -- GROUP BY

-- A2. Question: a customer at the Lakeside branch asks for Nepali-language
--     books under Rs 400 that are on the shelf now. Cheapest first.
SELECT b.title, b.price, s.copies
FROM   stock s
JOIN   book b    ON b.book_id    = s.book_id
JOIN   branch br ON br.branch_id = s.branch_id
WHERE  br.name = 'Lakeside'
  AND  b.language = 'Nepali'
  AND  b.price < 400
  AND  s.copies > 0
ORDER  BY b.price, b.title;

-- A3. Question: which 5 genres sold the most copies in 2026 (COMPLETED orders)?
SELECT g.name AS genre, SUM(l.qty) AS copies_sold
FROM   order_line l
JOIN   book_order o ON o.order_id = l.order_id
JOIN   book b       ON b.book_id  = l.book_id
JOIN   genre g      ON g.genre_id = b.genre_id
WHERE  o.status = 'COMPLETED'
  AND  o.ordered_at >= '2026-01-01'
GROUP  BY g.name
ORDER  BY copies_sold DESC
LIMIT  5;


-- ===============================================================================
--  PART B · VIEWS  (a saved SELECT with a name)
-- ===============================================================================

-- B1. Question: staff at every branch ask "how many copies of X do we have?"
--     all day. The answer needs a 4-table JOIN. Make it one short query.
CREATE VIEW v_branch_stock AS
SELECT br.branch_code, br.name AS branch, b.title, a.full_name AS author, s.copies
FROM   stock  s
JOIN   branch br ON br.branch_id = s.branch_id
JOIN   book   b  ON b.book_id    = s.book_id
JOIN   author a  ON a.author_id  = b.author_id;

-- Use it like a table: Lakeside's nearly empty shelves, no JOIN needed
SELECT title, author, copies
FROM   v_branch_stock
WHERE  branch = 'Lakeside' AND copies <= 1
ORDER  BY copies, title
LIMIT  6;

SELECT COUNT(*) AS lakeside_low_shelves
FROM   v_branch_stock
WHERE  branch = 'Lakeside' AND copies <= 1;

-- B2. Question: a box of 12 "Learning Git in 30 Days" arrives at Lakeside.
--     Does the view show it, or do we have to rebuild the view?
SELECT copies FROM v_branch_stock
WHERE  branch = 'Lakeside' AND title = 'Learning Git in 30 Days';      -- before

UPDATE stock SET copies = copies + 12
WHERE  branch_id = (SELECT branch_id FROM branch WHERE name = 'Lakeside')
  AND  book_id   = (SELECT book_id FROM book WHERE title = 'Learning Git in 30 Days');

SELECT copies FROM v_branch_stock
WHERE  branch = 'Lakeside' AND title = 'Learning Git in 30 Days';      -- after: live

-- B3. Question: cashiers need a staff phone list for their branch,
--     but must NEVER see salaries.
CREATE VIEW v_staff_directory AS
SELECT s.full_name, s.job_title, br.name AS branch
FROM   staff  s
JOIN   branch br ON br.branch_id = s.branch_id;

-- A role belongs to the whole SERVER, not to one database, so create it only
-- if it is missing (on the slide this is simply: CREATE ROLE cashier_role;)
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'cashier_role') THEN
    CREATE ROLE cashier_role;                        -- a group of users
  END IF;
END
$$;
GRANT SELECT ON v_staff_directory TO cashier_role;   -- the view only, not the table

SET ROLE cashier_role;                               -- pretend to be a cashier
SELECT full_name, salary FROM staff;                 -- ERROR on purpose: permission denied
SELECT * FROM v_staff_directory WHERE branch = 'Lakeside';
RESET ROLE;                                          -- back to postgres


-- ===============================================================================
--  PART C · VIEW vs MATERIALIZED VIEW, side by side
--  The SAME SELECT saved twice: once as a view, once as a materialized view.
-- ===============================================================================

-- C1. Question: head office wants revenue per month for its dashboard.
--     Build it both ways from the same SELECT.
CREATE VIEW v_monthly_sales AS
SELECT date_trunc('month', o.ordered_at)::date AS month,
       COUNT(DISTINCT o.order_id)              AS orders,
       SUM(l.qty)                              AS copies,
       SUM(l.qty * l.unit_price)               AS revenue
FROM   book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
GROUP  BY 1;

CREATE MATERIALIZED VIEW mv_monthly_sales AS
SELECT date_trunc('month', o.ordered_at)::date AS month,
       COUNT(DISTINCT o.order_id)              AS orders,
       SUM(l.qty)                              AS copies,
       SUM(l.qty * l.unit_price)               AS revenue
FROM   book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
GROUP  BY 1;

SELECT * FROM v_monthly_sales  WHERE month >= '2026-09-01' ORDER BY month;
SELECT * FROM mv_monthly_sales WHERE month >= '2026-09-01' ORDER BY month;

-- C2. Question: where do the rows live, and how much disk does each use?
SELECT c.relname AS name,
       CASE c.relkind WHEN 'r' THEN 'table'
                      WHEN 'v' THEN 'view'
                      WHEN 'm' THEN 'materialized view' END AS kind,
       pg_size_pretty(pg_total_relation_size(c.oid)) AS disk_space
FROM   pg_class c
WHERE  c.relname IN ('book_order', 'order_line', 'v_monthly_sales', 'mv_monthly_sales')
ORDER  BY pg_total_relation_size(c.oid) DESC;

SELECT pg_get_viewdef('v_monthly_sales') IS NOT NULL AS view_keeps_its_select,
       (SELECT COUNT(*) FROM mv_monthly_sales)       AS rows_saved_in_mv;

-- C3. Question: how much work does each do to answer?
EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT * FROM v_monthly_sales  WHERE month = '2026-11-01';

EXPLAIN (ANALYZE, COSTS OFF, SUMMARY ON)
SELECT * FROM mv_monthly_sales WHERE month = '2026-11-01';

-- C4. Question: a walk-in customer buys 2 x Walking Lumbini and 1 x
--     Sanu and the Happy Dolphin at New Road at 11:30 on 8 December.
--     Do both objects show the sale?
INSERT INTO book_order (member_id, branch_id, staff_id, ordered_at, channel, status)
VALUES (NULL, 1, 6, '2026-12-08 11:30', 'STORE', 'COMPLETED')
RETURNING order_id;

INSERT INTO order_line (order_id, book_id, qty, unit_price)
VALUES (13707, 51,  2, 1110),          -- 13707 = the order_id RETURNING gave you
       (13707, 333, 1, 370)
RETURNING order_id, book_id, qty, unit_price;

SELECT 'view' AS source, * FROM v_monthly_sales  WHERE month = '2026-12-01'
UNION ALL
SELECT 'materialized view',   * FROM mv_monthly_sales WHERE month = '2026-12-01';

-- C5. Question: make the dashboard catch up, without blocking people who are
--     reading it during the refresh.
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales;   -- ERROR on purpose: needs a UNIQUE index

CREATE UNIQUE INDEX ux_mv_monthly_sales ON mv_monthly_sales (month);

\timing on
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales;
\timing off

SELECT 'view' AS source, * FROM v_monthly_sales  WHERE month = '2026-12-01'
UNION ALL
SELECT 'materialized view',   * FROM mv_monthly_sales WHERE month = '2026-12-01';

-- C6. Question: can we write into them, or put an index on them?
UPDATE mv_monthly_sales SET revenue = 0 WHERE month = '2026-12-01';  -- ERROR on purpose
UPDATE v_monthly_sales  SET revenue = 0 WHERE month = '2026-12-01';  -- ERROR on purpose
CREATE INDEX ix_v_month ON v_monthly_sales (month);                  -- ERROR on purpose
CREATE INDEX ix_mv_revenue ON mv_monthly_sales (revenue);            -- works

-- ...but a SIMPLE view (one table, no GROUP BY) CAN be updated: PostgreSQL
-- passes the change through to the table underneath
CREATE VIEW v_book_prices AS
SELECT book_id, title, price FROM book;

UPDATE v_book_prices SET price = 270 WHERE title = 'Mitho Tara'
RETURNING title, price;                                              -- works
SELECT title, price FROM book WHERE title = 'Mitho Tara';            -- the table changed
DROP VIEW v_book_prices;

-- C7. On a real server: refresh every night at 2 AM with the pg_cron extension
--     (NOT run here: pg_cron must be installed by the server admin first)
-- SELECT cron.schedule('nightly-sales', '0 2 * * *',
--        'REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales');


-- ===============================================================================
--  PART D · FUNCTIONS  (give values in, get ONE value back; use inside SELECT)
-- ===============================================================================

-- D1. Question: a GOLD member and a PLATINUM member both ask the price of our
--     SQL books. Write the discount rule ONCE: SILVER full price, GOLD 5% off,
--     PLATINUM 10% off.
CREATE OR REPLACE FUNCTION member_price(p_price NUMERIC, p_tier member_tier)
RETURNS NUMERIC
LANGUAGE plpgsql
AS $$
BEGIN
  IF p_tier = 'PLATINUM' THEN
    RETURN ROUND(p_price * 0.90, 2);      -- 10% off
  ELSIF p_tier = 'GOLD' THEN
    RETURN ROUND(p_price * 0.95, 2);      --  5% off
  ELSE
    RETURN p_price;                       -- SILVER (or a walk-in): full price
  END IF;
END;
$$;

SELECT title, price,
       member_price(price, 'GOLD')     AS gold,
       member_price(price, 'PLATINUM') AS platinum
FROM   book
WHERE  title ILIKE '%sql%'
ORDER  BY price DESC;

-- D2. The same function in WHERE: Technology books a PLATINUM member
--     can buy for under Rs 1,000
SELECT title, price, member_price(price, 'PLATINUM') AS platinum
FROM   book
WHERE  genre_id = (SELECT genre_id FROM genre WHERE name = 'Technology')
  AND  member_price(price, 'PLATINUM') < 1000
ORDER  BY platinum;


-- ===============================================================================
--  PART E · STORED PROCEDURES  (a named job with several steps; run with CALL)
-- ===============================================================================

-- E1. Question: Hetauda opens on 20 December. Head office wants 5 copies of
--     the best-seller "Walking Lumbini" moved there from New Road. Check,
--     take, add: all three steps must happen, or none.
CREATE OR REPLACE PROCEDURE transfer_stock(p_book INT, p_from INT, p_to INT, p_qty INT)
LANGUAGE plpgsql
AS $$
DECLARE
  v_have INT;                                        -- a variable
BEGIN
  SELECT copies INTO v_have
  FROM   stock
  WHERE  branch_id = p_from AND book_id = p_book
  FOR UPDATE;                                        -- lock the row while we work

  IF COALESCE(v_have, 0) < p_qty THEN
    RAISE EXCEPTION 'Not enough stock: branch % has % copies, you asked for %',
                    p_from, COALESCE(v_have, 0), p_qty;
  END IF;

  UPDATE stock SET copies = copies - p_qty
  WHERE  branch_id = p_from AND book_id = p_book;

  INSERT INTO stock (branch_id, book_id, copies)
  VALUES (p_to, p_book, p_qty)
  ON CONFLICT (branch_id, book_id)                   -- the shelf row already exists?
  DO UPDATE SET copies = stock.copies + EXCLUDED.copies;

  RAISE NOTICE 'Moved % copies of book % from branch % to branch %',
               p_qty, p_book, p_from, p_to;
END;
$$;

-- find the ids first
SELECT book_id, title FROM book WHERE title = 'Walking Lumbini';
SELECT branch_id, branch_code, name FROM branch WHERE branch_code IN ('KTM-01', 'HTD-01');

SELECT branch_code, branch, copies FROM v_branch_stock
WHERE  title = 'Walking Lumbini' AND branch_code IN ('KTM-01', 'HTD-01');     -- before

CALL transfer_stock(51, 1, 13, 5);                   -- book 51, New Road -> Hetauda
CALL transfer_stock(51, 1, 13, 500);                 -- ERROR on purpose: not enough stock

SELECT branch_code, branch, copies FROM v_branch_stock
WHERE  title = 'Walking Lumbini' AND branch_code IN ('KTM-01', 'HTD-01')
ORDER  BY branch_code;                                                      -- after


-- ===============================================================================
--  PART F · TRIGGERS  (code that runs BY ITSELF when a row changes)
-- ===============================================================================

-- F1. Question: Ganga View Press raises the price of its Technology books by
--     5%. Next month the owner asks "who changed these prices, from what, when?"
CREATE TABLE book_price_log (
  log_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  book_id     INT           NOT NULL,
  old_price   NUMERIC(8,2),
  new_price   NUMERIC(8,2),
  changed_by  TEXT          NOT NULL DEFAULT current_user,
  changed_at  TIMESTAMP     NOT NULL DEFAULT now()
);

-- Step 1: the trigger FUNCTION (what to do)
CREATE OR REPLACE FUNCTION log_price_change()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  INSERT INTO book_price_log (book_id, old_price, new_price)
  VALUES (OLD.book_id, OLD.price, NEW.price);       -- OLD = before, NEW = after
  RETURN NEW;
END;
$$;

-- Step 2: the TRIGGER (when to do it)
CREATE TRIGGER trg_book_price_audit
AFTER UPDATE OF price ON book
FOR EACH ROW
WHEN (OLD.price IS DISTINCT FROM NEW.price)   -- only real changes
EXECUTE FUNCTION log_price_change();

UPDATE book SET price = ROUND(price * 1.05)          -- 5% up, whole rupees
WHERE  publisher_id = (SELECT publisher_id FROM publisher
                       WHERE  name = 'Ganga View Press')
  AND  genre_id     = (SELECT genre_id FROM genre
                       WHERE  name = 'Technology');

UPDATE book SET price = price                        -- saved, but not changed:
WHERE  genre_id = (SELECT genre_id FROM genre        -- WHEN skips these rows
                   WHERE  name = 'Poetry');

SELECT b.title, l.old_price, l.new_price, l.changed_by
FROM   book_price_log l
JOIN   book b ON b.book_id = l.book_id
ORDER  BY l.log_id;

-- F2. Question: at the Thamel till, the cashier adds books to a customer's
--     PENDING order. The price should fill itself, the shelf count should go
--     down, and nobody may sell copies the shelf does not have.
CREATE OR REPLACE FUNCTION sell_from_stock()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_branch INT;
  v_have   INT;
BEGIN
  IF NEW.unit_price IS NULL THEN                                  -- (1)
    SELECT price INTO NEW.unit_price FROM book WHERE book_id = NEW.book_id;
  END IF;

  SELECT branch_id INTO v_branch FROM book_order WHERE order_id = NEW.order_id;
  SELECT copies    INTO v_have   FROM stock
  WHERE  branch_id = v_branch AND book_id = NEW.book_id;

  IF COALESCE(v_have, 0) < NEW.qty THEN                           -- (2)
    RAISE EXCEPTION 'Only % copies left at branch %, cannot sell %',
                    COALESCE(v_have, 0), v_branch, NEW.qty;
  END IF;

  UPDATE stock SET copies = copies - NEW.qty                      -- (3)
  WHERE  branch_id = v_branch AND book_id = NEW.book_id;

  RETURN NEW;                                       -- BEFORE trigger: save this (changed) row
END;
$$;

CREATE TRIGGER trg_sell_from_stock
BEFORE INSERT ON order_line
FOR EACH ROW
EXECUTE FUNCTION sell_from_stock();

-- Order 13691 is a PENDING store order at Thamel (branch 2)
SELECT copies FROM v_branch_stock
WHERE  branch = 'Thamel' AND title = 'Learning SQL';             -- before

INSERT INTO order_line (order_id, book_id, qty)                  -- no unit_price typed
VALUES (13691, 101, 2);                                          -- book 101 = Learning SQL

SELECT order_id, book_id, qty, unit_price FROM order_line
WHERE  order_id = 13691 AND book_id = 101;                       -- price filled in
SELECT copies FROM v_branch_stock
WHERE  branch = 'Thamel' AND title = 'Learning SQL';             -- 2 fewer

INSERT INTO order_line (order_id, book_id, qty)                  -- ERROR on purpose
VALUES (13691, 89, 20);                                          -- 20 PostgreSQL for Beginners?


-- ===============================================================================
--  PART G · ALL TOGETHER: one CALL at the till
-- ===============================================================================

-- G1. Question: Radhika Karki (PLATINUM, member 1026) buys 2 x "Git Step by Step"
--     at Lakeside from cashier Shristi Magar (staff 43) and pays with Khalti.
--     One CALL must create the order, its line (at her member price), the
--     payment, and take the copies off the shelf.
CREATE OR REPLACE PROCEDURE place_order(
  p_member INT, p_branch INT, p_staff INT,
  p_book INT, p_qty INT, p_method pay_method)
LANGUAGE plpgsql
AS $$
DECLARE
  v_order INT;
  v_tier  member_tier;
  v_total NUMERIC(10,2);
BEGIN
  SELECT tier INTO v_tier FROM member WHERE member_id = p_member;   -- NULL for a walk-in

  INSERT INTO book_order (member_id, branch_id, staff_id, ordered_at, channel, status)
  VALUES (p_member, p_branch, p_staff, now(), 'STORE', 'COMPLETED')
  RETURNING order_id INTO v_order;

  INSERT INTO order_line (order_id, book_id, qty, unit_price)       -- trigger fires here
  SELECT v_order, p_book, p_qty, member_price(price, COALESCE(v_tier, 'SILVER'))
  FROM   book WHERE book_id = p_book;

  SELECT SUM(qty * unit_price) INTO v_total
  FROM   order_line WHERE order_id = v_order;

  INSERT INTO payment (order_id, method, amount, paid_at)
  VALUES (v_order, p_method, v_total, now());

  RAISE NOTICE 'Order % done: Rs % paid by %', v_order, v_total, p_method;
END;
$$;

SELECT copies FROM v_branch_stock
WHERE  branch = 'Lakeside' AND title = 'Git Step by Step';       -- before

CALL place_order(1026, 6, 43, 409, 2, 'KHALTI');                 -- book 409 = Git Step by Step

SELECT copies FROM v_branch_stock
WHERE  branch = 'Lakeside' AND title = 'Git Step by Step';       -- 2 fewer

SELECT p.order_id, p.method, p.amount, l.qty, l.unit_price
FROM   payment p
JOIN   order_line l ON l.order_id = p.order_id
WHERE  p.order_id = (SELECT MAX(order_id) FROM book_order);

-- the live view already has the sale; the dashboard MV does not, until REFRESH
SELECT (SELECT SUM(revenue) FROM v_monthly_sales)
     - (SELECT SUM(revenue) FROM mv_monthly_sales) AS missing_from_dashboard;
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales;
SELECT (SELECT SUM(revenue) FROM v_monthly_sales)
     - (SELECT SUM(revenue) FROM mv_monthly_sales) AS missing_from_dashboard;

SELECT COUNT(*) AS orders FROM book_order;                       -- before the bad CALL
CALL place_order(1026, 6, 43, 409, 100, 'CASH');                 -- ERROR on purpose
SELECT COUNT(*) AS orders FROM book_order;                       -- unchanged: CALL undone


-- ===============================================================================
--  YOUR TURN · MODEL ANSWERS
--  (run after everything above; the outputs on the slides assume that)
-- ===============================================================================

-- T1. VIEW v_sold_out: every shelf with 0 copies (branch, title, author).
--     Which 5 branches have the most sold-out shelves?
CREATE VIEW v_sold_out AS
SELECT branch, title, author
FROM   v_branch_stock                    -- a view can be built on another view
WHERE  copies = 0;

SELECT branch, COUNT(*) AS sold_out_shelves
FROM   v_sold_out
GROUP  BY branch
ORDER  BY sold_out_shelves DESC, branch
LIMIT  5;

-- T2. MATERIALIZED VIEW mv_book_sales: copies sold per book on COMPLETED orders.
--     Show the top 3, sell one more copy of the No. 1 book, prove the MV is
--     stale, then refresh it.
CREATE MATERIALIZED VIEW mv_book_sales AS
SELECT b.book_id, b.title, SUM(l.qty) AS copies_sold
FROM   order_line l
JOIN   book_order o ON o.order_id = l.order_id
JOIN   book       b ON b.book_id  = l.book_id
WHERE  o.status = 'COMPLETED'
GROUP  BY b.book_id, b.title;

SELECT title, copies_sold FROM mv_book_sales
ORDER  BY copies_sold DESC, title LIMIT 3;
CALL place_order(NULL, 1, 6, 51, 1, 'CASH');   -- walk-in: 1 Walking Lumbini
SELECT copies_sold FROM mv_book_sales WHERE title = 'Walking Lumbini';
REFRESH MATERIALIZED VIEW mv_book_sales;
SELECT copies_sold FROM mv_book_sales WHERE title = 'Walking Lumbini';

-- T3. FUNCTION order_total(order_id): the value of one order.
CREATE OR REPLACE FUNCTION order_total(p_order INT)
RETURNS NUMERIC
LANGUAGE sql
AS $$
  SELECT COALESCE(SUM(qty * unit_price), 0)
  FROM   order_line
  WHERE  order_id = p_order;
$$;

SELECT order_id, status, channel, order_total(order_id) AS total
FROM   book_order
WHERE  order_id IN (13610, 13691, 13707)
ORDER  BY order_id;

-- T4. TRIGGER: when an order changes to COMPLETED, give the member
--     1 loyalty point for every Rs 100 (whole hundreds only).
CREATE OR REPLACE FUNCTION award_points()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.status = 'COMPLETED' AND OLD.status <> 'COMPLETED'
     AND NEW.member_id IS NOT NULL THEN
    UPDATE member
    SET    points = points + FLOOR(order_total(NEW.order_id) / 100)
    WHERE  member_id = NEW.member_id;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_award_points
AFTER UPDATE OF status ON book_order
FOR EACH ROW
EXECUTE FUNCTION award_points();

SELECT full_name, points FROM member WHERE member_id = 34;        -- Kalpana Rai: before
UPDATE book_order SET status = 'COMPLETED' WHERE order_id = 13610; -- her Rs 4,070 order
SELECT full_name, points FROM member WHERE member_id = 34;        -- +40
