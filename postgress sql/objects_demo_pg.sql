-- ===============================================================================
--  SAJILO BOOKS : VIEWS, MATERIALIZED VIEWS, FUNCTIONS, PROCEDURES, TRIGGERS
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  Every example from the slides, in slide order, plus the answers to the
--  "Your turn" exercises at the end.
--
--  HOW TO RUN (PostgreSQL 15 or newer)
--    1. Load a FRESH copy first:  sajilo_books_pg.sql   (it resets everything)
--    2. Then run this file top to bottom:
--         psql   : \i path/to/objects_demo_pg.sql
--         DBeaver: open it in a SQL editor on sajilo_books, Execute SQL Script (Alt+X)
--  The outputs on the slides are what PostgreSQL printed when the file was run
--  this way. Four statements FAIL ON PURPOSE (marked "ERROR on purpose"):
--  psql prints the error and carries on; DBeaver asks, choose "Skip".
--  In DBeaver keep AUTO-COMMIT on (the default) for this file: in manual-commit
--  mode one error makes PostgreSQL ignore everything until you ROLLBACK.
--  Tip for DBeaver: to run one CREATE FUNCTION / PROCEDURE block on its own,
--  select the whole block (from CREATE down to $$;) and press Ctrl+Enter.
-- ===============================================================================

DROP MATERIALIZED VIEW IF EXISTS mv_monthly_sales, mv_book_sales;
DROP VIEW  IF EXISTS v_branch_stock, v_staff_directory, v_low_stock;
DROP TABLE IF EXISTS book_price_log;
DROP TRIGGER IF EXISTS trg_book_price_audit  ON book;
DROP TRIGGER IF EXISTS trg_sell_from_stock   ON order_line;
DROP TRIGGER IF EXISTS trg_award_points      ON book_order;
DROP ROLE  IF EXISTS cashier_role;


-- ===============================================================================
--  PART A · FIRST QUERIES (warm-up)
-- ===============================================================================

-- A1. Books that cost more than Rs 1,000, dearest first
SELECT title, author, price
FROM   book
WHERE  price > 1000
ORDER  BY price DESC;

-- A2. Copies of each book across ALL branches: the top 5
SELECT b.title, SUM(s.copies) AS total_copies
FROM   book b
JOIN   stock s ON s.book_id = b.book_id
GROUP  BY b.book_id, b.title
ORDER  BY total_copies DESC, b.title
LIMIT  5;


-- ===============================================================================
--  PART B · VIEWS  (a saved SELECT with a name)
-- ===============================================================================

-- B1. Real world: shop-floor staff want "what do we have on our shelf?"
--     without writing a 3-table JOIN every time.
CREATE VIEW v_branch_stock AS
SELECT br.name AS branch, b.title, b.author, s.copies
FROM   stock  s
JOIN   branch br ON br.branch_id = s.branch_id
JOIN   book   b  ON b.book_id    = s.book_id;

SELECT title, copies
FROM   v_branch_stock
WHERE  branch = 'Lakeside'
ORDER  BY copies DESC, title;

-- B2. A view is always LIVE: change the table, the view shows it at once.
UPDATE stock SET copies = 20
WHERE  branch_id = 3 AND book_id = 8;                -- Cosmos at Lakeside: 1 -> 20

SELECT title, copies FROM v_branch_stock
WHERE  branch = 'Lakeside' AND title = 'Cosmos';

UPDATE stock SET copies = 1
WHERE  branch_id = 3 AND book_id = 8;                -- put it back to 1

-- B3. Real world: cashiers may see WHO works where, but never the SALARY.
CREATE VIEW v_staff_directory AS
SELECT s.full_name, s.job_title, br.name AS branch
FROM   staff  s
JOIN   branch br ON br.branch_id = s.branch_id;

CREATE ROLE cashier_role;                            -- a group of users
GRANT SELECT ON v_staff_directory TO cashier_role;   -- the view only, not the table

SET ROLE cashier_role;                               -- pretend to be a cashier
SELECT * FROM staff;                                 -- ERROR on purpose: permission denied
SELECT * FROM v_staff_directory WHERE branch = 'Lakeside';
RESET ROLE;                                          -- back to postgres


-- ===============================================================================
--  PART C · MATERIALIZED VIEWS  (a saved SELECT + a saved copy of its rows)
-- ===============================================================================

-- C1. Real world: the owner's dashboard, "sales per month".
--     On millions of rows this is slow, so we compute it once and keep the result.
CREATE MATERIALIZED VIEW mv_monthly_sales AS
SELECT date_trunc('month', o.ordered_at)::date AS month,
       COUNT(DISTINCT o.order_id)              AS orders,
       SUM(l.qty * l.unit_price)               AS revenue
FROM   book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
GROUP  BY 1;

SELECT * FROM mv_monthly_sales
WHERE  month >= '2026-06-01'
ORDER  BY month;

-- C2. A materialized view is a SNAPSHOT: a new sale does NOT appear by itself.
INSERT INTO book_order (member_id, branch_id, ordered_at, status)
VALUES (NULL, 1, '2026-12-08 11:00', 'COMPLETED')    -- walk-in customer, today
RETURNING order_id;

INSERT INTO order_line (order_id, book_id, qty, unit_price)
VALUES (22, 5, 2, 1250);                             -- 2 x Atomic Habits

SELECT * FROM mv_monthly_sales WHERE month = '2026-12-01';   -- 0 rows: stale!

REFRESH MATERIALIZED VIEW mv_monthly_sales;          -- run the SELECT again, save new rows

SELECT * FROM mv_monthly_sales WHERE month = '2026-12-01';   -- now 1 row

-- C3. Refresh without blocking readers (needs a UNIQUE index on the MV)
CREATE UNIQUE INDEX ux_mv_monthly_sales ON mv_monthly_sales (month);
REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales;


-- ===============================================================================
--  PART D · FUNCTIONS  (give values in, get ONE value back; use inside SELECT)
-- ===============================================================================

-- D1. Real world: the member discount. SILVER pays full price, GOLD 5% off,
--     PLATINUM 10% off. Write the rule ONCE; every report and app uses it.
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
    RETURN p_price;                       -- SILVER: full price
  END IF;
END;
$$;

SELECT title, price,
       member_price(price, 'GOLD')     AS gold,
       member_price(price, 'PLATINUM') AS platinum
FROM   book
WHERE  genre_id = 2                                  -- Nepali Literature
ORDER  BY title;


-- ===============================================================================
--  PART E · STORED PROCEDURES  (a named job with several steps; run with CALL)
-- ===============================================================================

-- E1. Real world: move copies of a book from one branch to another.
--     Check first, then take from one shelf and add to the other.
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

-- book 1 = Palpasa Cafe · branch 1 = New Road · branch 3 = Lakeside
CALL transfer_stock(1, 1, 3, 3);
CALL transfer_stock(1, 1, 3, 50);                    -- ERROR on purpose: not enough stock

SELECT branch, copies FROM v_branch_stock
WHERE  title = 'Palpasa Cafe' AND branch IN ('New Road', 'Lakeside')
ORDER  BY branch;


-- ===============================================================================
--  PART F · TRIGGERS  (code that runs BY ITSELF when a row changes)
-- ===============================================================================

-- F1. Real world: an audit trail. Every price change is written down:
--     which book, old price, new price, who, when.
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
WHEN (OLD.price IS DISTINCT FROM NEW.price)          -- only if the price really changed
EXECUTE FUNCTION log_price_change();

UPDATE book SET price = 700 WHERE title = 'Palpasa Cafe';
UPDATE book SET price = price * 0.90 WHERE genre_id = 3;     -- Science sale: 10% off

SELECT b.title, l.old_price, l.new_price, l.changed_by
FROM   book_price_log l
JOIN   book b ON b.book_id = l.book_id
ORDER  BY l.log_id;

-- F2. Real world: the till. When a sale line is added the trigger
--     (1) fills in today's price if the cashier left it out,
--     (2) refuses to sell more copies than the shelf has,
--     (3) takes the copies off the shelf.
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

-- Try it: order 21 is a PENDING order at New Road (branch 1)
SELECT copies FROM stock WHERE branch_id = 1 AND book_id = 9;    -- The Gruffalo: before

INSERT INTO order_line (order_id, book_id, qty)                  -- no unit_price typed
VALUES (21, 9, 2);

SELECT order_id, book_id, qty, unit_price FROM order_line
WHERE  order_id = 21 AND book_id = 9;                            -- price filled in
SELECT copies FROM stock WHERE branch_id = 1 AND book_id = 9;    -- 2 fewer

INSERT INTO order_line (order_id, book_id, qty)                  -- ERROR on purpose
VALUES (21, 8, 5);                                               -- only 2 Cosmos at New Road


-- ===============================================================================
--  PART G · ALL TOGETHER: one CALL at the till
-- ===============================================================================

-- G1. The checkout procedure: order + line + payment in one go.
--     The trigger from F2 fills the price and updates the stock by itself.
CREATE OR REPLACE PROCEDURE place_order(
  p_member INT, p_branch INT, p_book INT, p_qty INT, p_method pay_method)
LANGUAGE plpgsql
AS $$
DECLARE
  v_order INT;
  v_total NUMERIC(10,2);
BEGIN
  INSERT INTO book_order (member_id, branch_id, ordered_at, status)
  VALUES (p_member, p_branch, now(), 'COMPLETED')
  RETURNING order_id INTO v_order;

  INSERT INTO order_line (order_id, book_id, qty)      -- trigger fires here
  VALUES (v_order, p_book, p_qty);

  SELECT SUM(qty * unit_price) INTO v_total
  FROM   order_line WHERE order_id = v_order;

  INSERT INTO payment (order_id, method, amount)
  VALUES (v_order, p_method, v_total);

  RAISE NOTICE 'Order % done: Rs % paid by %', v_order, v_total, p_method;
END;
$$;

-- Hira Sapkota (member 8) buys 2 x Seto Dharti (book 2) at Lakeside (branch 3), pays by eSewa
SELECT copies FROM v_branch_stock WHERE branch = 'Lakeside' AND title = 'Seto Dharti';
CALL place_order(8, 3, 2, 2, 'ESEWA');
SELECT copies FROM v_branch_stock WHERE branch = 'Lakeside' AND title = 'Seto Dharti';

SELECT order_id, method, amount FROM payment WHERE order_id = 23;

CALL place_order(8, 3, 2, 9, 'CASH');               -- ERROR on purpose: only 2 left
SELECT COUNT(*) AS orders FROM book_order;           -- still 23: the whole CALL was undone


-- ===============================================================================
--  YOUR TURN · MODEL ANSWERS
--  (run after everything above; the outputs on the slides assume that)
-- ===============================================================================

-- T1. VIEW v_low_stock: every shelf with fewer than 3 copies (branch, title, copies),
--     fewest first.
CREATE VIEW v_low_stock AS
SELECT br.name AS branch, b.title, s.copies
FROM   stock  s
JOIN   branch br ON br.branch_id = s.branch_id
JOIN   book   b  ON b.book_id    = s.book_id
WHERE  s.copies < 3;

SELECT * FROM v_low_stock ORDER BY copies, branch, title;

-- T2. MATERIALIZED VIEW mv_book_sales: copies sold per book on COMPLETED orders.
--     Show the top 3, sell one more Gruffalo, prove the MV is stale, refresh it.
CREATE MATERIALIZED VIEW mv_book_sales AS
SELECT b.title, SUM(l.qty) AS copies_sold
FROM   order_line l
JOIN   book_order o ON o.order_id = l.order_id
JOIN   book       b ON b.book_id  = l.book_id
WHERE  o.status = 'COMPLETED'
GROUP  BY b.book_id, b.title;

SELECT * FROM mv_book_sales ORDER BY copies_sold DESC, title LIMIT 3;
CALL place_order(NULL, 2, 9, 1, 'CASH');             -- 1 Gruffalo at Pulchowk
SELECT copies_sold FROM mv_book_sales WHERE title = 'The Gruffalo';   -- still old
REFRESH MATERIALIZED VIEW mv_book_sales;
SELECT copies_sold FROM mv_book_sales WHERE title = 'The Gruffalo';   -- +1

-- T3. FUNCTION order_total(order_id): the value of one order.
CREATE OR REPLACE FUNCTION order_total(p_order INT)
RETURNS NUMERIC
LANGUAGE sql
AS $$
  SELECT COALESCE(SUM(qty * unit_price), 0)
  FROM   order_line
  WHERE  order_id = p_order;
$$;

SELECT order_id, status, order_total(order_id) AS total
FROM   book_order
WHERE  order_id IN (10, 18, 21)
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

SELECT full_name, points FROM member WHERE member_id = 5;        -- Eshan: before
UPDATE book_order SET status = 'COMPLETED' WHERE order_id = 18;  -- his Rs 1,100 order
SELECT full_name, points FROM member WHERE member_id = 5;        -- +11
