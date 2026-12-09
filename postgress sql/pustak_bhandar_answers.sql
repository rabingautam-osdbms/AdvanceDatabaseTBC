-- ===============================================================================
--  PUSTAK BHANDAR (PostgreSQL) : MODEL ANSWERS to the 16 practice questions
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  Try every question yourself first, then compare. Different SQL can also be
--  right: compare the ROWS, not the spelling.
--  Run on a freshly loaded pustak_bhandar (run pustak_bhandar_pg.sql again to reset).
--  Questions 13-15 create objects (v_order_totals, mv_branch_month, top_books);
--  question 16 changes data inside a transaction and rolls it back.
--  The output under each answer is what PostgreSQL printed (psql).
-- ===============================================================================


-- ###############################################################################
-- LEVEL 1 · WARM-UP (one table: WHERE, ORDER BY, LIMIT, NULL, ILIKE)
-- ###############################################################################

-- -------------------------------------------------------------------------------
-- 1. The 5 most expensive books that are still in print: title and price.
SELECT title, price
FROM   book
WHERE  in_print
ORDER  BY price DESC, title
LIMIT  5;
-- Why: in_print is a BOOLEAN, so WHERE in_print is enough (no = TRUE needed). The
-- second sort column makes ties predictable.
--
-- Output:
--                 title               |  price
--   ----------------------------------+---------
--    Practical Java Step by Step      | 2575.00
--    Learning Web Design              | 2545.00
--    Learning JavaScript Step by Step | 2395.00
--    Learning Algorithms Step by Step | 2295.00
--    Practical Git                    | 2240.00
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 2. Which 5 cities have the most members? Show the city and how many members live
--    there.
SELECT city, COUNT(*) AS members
FROM   member
GROUP  BY city
ORDER  BY members DESC, city
LIMIT  5;
-- Why: GROUP BY makes one row per city; ORDER BY can use the alias members.
--
-- Output:
--       city    | members
--   ------------+---------
--    Kathmandu  |     818
--    Lalitpur   |     294
--    Pokhara    |     248
--    Biratnagar |     159
--    Bhaktapur  |     158
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 3. Find every book with 'sql' in its title, in any letter case. Then try LIKE
--    '%sql%': why does it find nothing?
SELECT title, price
FROM   book
WHERE  title ILIKE '%sql%'
ORDER  BY title;

SELECT COUNT(*) AS with_like FROM book WHERE title LIKE '%sql%';
-- Why: In PostgreSQL LIKE is case-sensitive ('sql' is not 'SQL'). ILIKE ignores case.
-- MySQL's LIKE usually ignores case, so this surprises MySQL users.
--
-- Output:
--             title           |  price
--   --------------------------+---------
--    Learning SQL             | 2125.00
--    PostgreSQL for Beginners | 2200.00
--    PostgreSQL Step by Step  | 1960.00
--    SQL for Beginners        | 1700.00
--   (4 rows)
--
--    with_like
--   -----------
--            0
--   (1 row)

-- -------------------------------------------------------------------------------
-- 4. How many members have no e-mail address, and how many have no birth date?
--    Count both in ONE query. (Then see what WHERE email = NULL returns.)
SELECT COUNT(*)                     AS members,
       COUNT(*) - COUNT(email)      AS no_email,
       COUNT(*) - COUNT(birth_date) AS no_birth_date
FROM   member;

SELECT COUNT(*) AS wrong_way FROM member WHERE email = NULL;
-- Why: COUNT(column) skips NULLs, COUNT(*) does not, so the difference is the number of
-- NULLs. = NULL is never true: use IS NULL.
--
-- Output:
--    members | no_email | no_birth_date
--   ---------+----------+---------------
--       2500 |      198 |           254
--   (1 row)
--
--    wrong_way
--   -----------
--            0
--   (1 row)

-- ###############################################################################
-- LEVEL 2 · JOIN + GROUP BY (HAVING, FILTER)
-- ###############################################################################

-- -------------------------------------------------------------------------------
-- 5. The top 5 branches by revenue from COMPLETED orders in 2025: branch name,
--    number of orders, revenue.
SELECT br.name AS branch, COUNT(DISTINCT o.order_id) AS orders,
       SUM(l.qty * l.unit_price) AS revenue
FROM   book_order o
JOIN   branch br    ON br.branch_id = o.branch_id
JOIN   order_line l ON l.order_id   = o.order_id
WHERE  o.status = 'COMPLETED'
  AND  o.ordered_at >= '2025-01-01' AND o.ordered_at < '2026-01-01'
GROUP  BY br.branch_id, br.name
ORDER  BY revenue DESC
LIMIT  5;
-- Why: Revenue = qty x unit_price on the lines (not book.price: the festival sale
-- changed prices). COUNT(DISTINCT ...) because an order has several lines.
--
-- Output:
--     branch   | orders |  revenue
--   -----------+--------+------------
--    New Road  |    657 | 1364022.50
--    Baneshwor |    520 | 1102306.00
--    Pulchowk  |    537 | 1099927.00
--    Thamel    |    560 | 1090087.00
--    Lakeside  |    498 | 1075672.00
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 6. The 5 best-selling authors (copies on COMPLETED orders), with their country.
SELECT a.full_name AS author, a.country, SUM(l.qty) AS copies_sold
FROM   order_line l
JOIN   book_order o ON o.order_id  = l.order_id
JOIN   book b       ON b.book_id   = l.book_id
JOIN   author a     ON a.author_id = b.author_id
WHERE  o.status = 'COMPLETED'
GROUP  BY a.author_id, a.full_name, a.country
ORDER  BY copies_sold DESC
LIMIT  5;
-- Why: Four tables, one chain: order_line -> book -> author, plus book_order for the
-- status. Group by the key (author_id) so two authors with the same name stay apart.
--
-- Output:
--        author      | country | copies_sold
--   -----------------+---------+-------------
--    Adam Kapoor     | Spain   |        1567
--    Amit Subedi     | Nepal   |        1378
--    Daniel Varga    | Spain   |        1004
--    Anil Koirala    | Nepal   |         908
--    Yubaraj Acharya | Nepal   |         768
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 7. The average rating per genre, only for genres with at least 200 reviews. Best
--    first.
SELECT g.name AS genre, COUNT(*) AS reviews,
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM   review r
JOIN   book b  ON b.book_id  = r.book_id
JOIN   genre g ON g.genre_id = b.genre_id
GROUP  BY g.genre_id, g.name
HAVING COUNT(*) >= 200
ORDER  BY avg_rating DESC;
-- Why: WHERE filters rows before grouping; HAVING filters groups after. A count can
-- only be tested in HAVING.
--
-- Output:
--          genre       | reviews | avg_rating
--   -------------------+---------+------------
--    Self-Help         |     222 |       3.91
--    Travel            |     221 |       3.61
--    Nepali Literature |     389 |       3.59
--    Fiction           |     441 |       3.45
--    Children          |     274 |       3.41
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 8. How many payments used each method, with one column per year (2024, 2025,
--    2026)? Which method is growing fastest?
SELECT method,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM paid_at) = 2024) AS y2024,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM paid_at) = 2025) AS y2025,
       COUNT(*) FILTER (WHERE EXTRACT(YEAR FROM paid_at) = 2026) AS y2026
FROM   payment
GROUP  BY method
ORDER  BY method;
-- Why: FILTER (WHERE ...) is PostgreSQL's tidy way to count only some rows of a group
-- (MySQL: SUM(CASE WHEN ... THEN 1 ELSE 0 END)). FONEPAY grows almost 6x while CASH
-- shrinks. ENUM values sort in CREATE TYPE order.
--
-- Output:
--    method  | y2024 | y2025 | y2026
--   ---------+-------+-------+-------
--    CASH    |  1782 |  1655 |  1327
--    CARD    |   583 |   825 |   899
--    ESEWA   |   618 |  1029 |  1248
--    KHALTI  |   343 |   603 |   791
--    FONEPAY |   173 |   496 |  1022
--   (5 rows)

-- ###############################################################################
-- LEVEL 3 · SUBQUERIES, CTEs AND WINDOW FUNCTIONS
-- ###############################################################################

-- -------------------------------------------------------------------------------
-- 9. Books that have never been sold: how many are there, and which are the 5 most
--    expensive of them?
SELECT COUNT(*) AS never_sold
FROM   book b
WHERE  NOT EXISTS (SELECT 1 FROM order_line l WHERE l.book_id = b.book_id);

SELECT b.title, b.price, b.in_print
FROM   book b
WHERE  NOT EXISTS (SELECT 1 FROM order_line l WHERE l.book_id = b.book_id)
ORDER  BY b.price DESC
LIMIT  5;
-- Why: NOT EXISTS asks 'is there no matching line?' for each book. A LEFT JOIN ...
-- WHERE l.book_id IS NULL gives the same rows.
--
-- Output:
--    never_sold
--   ------------
--            40
--   (1 row)
--
--                 title               |  price  | in_print
--   ----------------------------------+---------+----------
--    Learning JavaScript Step by Step | 2395.00 | t
--    The Science of Glaciers          | 2160.00 | f
--    Understanding Glaciers           | 2020.00 | f
--    Cloud Computing for Beginners    | 1980.00 | t
--    PostgreSQL Step by Step          | 1960.00 | t
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 10. Data check: find COMPLETED orders that have NO payment row. Show the order,
--     branch code, date, channel and the amount that should have been paid.
SELECT o.order_id, br.branch_code, o.ordered_at::date AS ordered_on, o.channel,
       SUM(l.qty * l.unit_price) AS amount_due
FROM   book_order o
JOIN   branch br    ON br.branch_id = o.branch_id
JOIN   order_line l ON l.order_id   = o.order_id
WHERE  o.status = 'COMPLETED'
  AND  NOT EXISTS (SELECT 1 FROM payment p WHERE p.order_id = o.order_id)
GROUP  BY o.order_id, br.branch_code
ORDER  BY o.order_id;
-- Why: Six sales were never recorded as paid: real databases have mistakes like this,
-- and NOT EXISTS finds them. ::date is PostgreSQL's short cast. Grouping by the primary
-- key o.order_id lets you show o's other columns.
--
-- Output:
--    order_id | branch_code | ordered_on | channel | amount_due
--   ----------+-------------+------------+---------+------------
--        2241 | LTP-01      | 2024-09-15 | STORE   |    3310.00
--        4967 | BKT-01      | 2025-05-01 | STORE   |    4675.00
--        6275 | BTW-01      | 2025-08-23 | STORE   |     495.00
--        9381 | KTM-01      | 2026-03-21 | STORE   |    1550.00
--       12202 | KTM-03      | 2026-09-30 | STORE   |    5390.00
--       12601 | BKT-01      | 2026-10-17 | STORE   |     477.00
--   (6 rows)

-- -------------------------------------------------------------------------------
-- 11. The best-selling book in each genre (copies on COMPLETED orders). Use a
--     window function.
WITH sales AS (
  SELECT g.name AS genre, b.title, SUM(l.qty) AS copies,
         RANK() OVER (PARTITION BY g.genre_id
                      ORDER BY SUM(l.qty) DESC) AS rnk
  FROM   order_line l
  JOIN   book_order o ON o.order_id = l.order_id
  JOIN   book b       ON b.book_id  = l.book_id
  JOIN   genre g      ON g.genre_id = b.genre_id
  WHERE  o.status = 'COMPLETED'
  GROUP  BY g.genre_id, g.name, b.book_id, b.title
)
SELECT genre, title, copies
FROM   sales
WHERE  rnk = 1
ORDER  BY copies DESC;
-- Why: PARTITION BY restarts the ranking for every genre. A window result cannot go in
-- WHERE directly, so the CTE computes it first. RANK keeps ties; ROW_NUMBER would pick
-- one. Cookery has no books, so 11 rows.
--
-- Output:
--          genre       |           title            | copies
--   -------------------+----------------------------+--------
--    Travel            | Walking Lumbini            |   1221
--    Self-Help         | Small Patience, Big Budget |    904
--    Fiction           | The Bridge of Bhaktapur    |    823
--    Children          | Sanu and the Happy Dolphin |    685
--    Technology        | Git Step by Step           |    656
--    Nepali Literature | Seto Khola                 |    423
--    Science           | The Science of Plants      |    354
--    History           | The Forts of Ilam          |    328
--    Biography         | Remembering Sameer Karki   |    256
--    Business          | The Bold Price             |    200
--    Poetry            | Saathi Ka Kabita           |     37
--   (11 rows)

-- -------------------------------------------------------------------------------
-- 12. Monthly revenue (COMPLETED orders) for July to December 2026, with the %
--     change from the month before. Why does December look so bad?
WITH monthly AS (
  SELECT date_trunc('month', o.ordered_at) AS month,
         SUM(l.qty * l.unit_price)       AS revenue
  FROM   book_order o
  JOIN   order_line l ON l.order_id = o.order_id
  WHERE  o.status = 'COMPLETED'
  GROUP  BY 1
), with_prev AS (
  SELECT month, revenue, LAG(revenue) OVER (ORDER BY month) AS prev
  FROM   monthly
)
SELECT to_char(month, 'YYYY-MM') AS month, revenue,
       ROUND(100 * (revenue - prev) / prev, 1) AS change_pct
FROM   with_prev
WHERE  month >= '2026-07-01'
ORDER  BY month;
-- Why: LAG reads the previous row. Filter AFTER the window: if WHERE kept only July
-- onwards first, July would have no previous month. October is the festival sale;
-- December holds only 7 days so far, so -86% is not a crash.
--
-- Output:
--     month  |  revenue   | change_pct
--   ---------+------------+------------
--    2026-07 |  770705.00 |        4.8
--    2026-08 |  815035.00 |        5.8
--    2026-09 |  945800.00 |       16.0
--    2026-10 | 1446830.00 |       53.0
--    2026-11 | 1176080.00 |      -18.7
--    2026-12 |  163390.00 |      -86.1
--   (6 rows)

-- ###############################################################################
-- LEVEL 4 · POSTGRESQL TOOLS (view, materialized view, function, transaction)
-- ###############################################################################

-- -------------------------------------------------------------------------------
-- 13. Create a view v_order_totals with one row per order (its columns plus items
--     and total). Use it: for 2026 COMPLETED orders, compare STORE and ONLINE
--     (orders, average items, average value).
CREATE OR REPLACE VIEW v_order_totals AS
SELECT o.order_id, o.member_id, o.branch_id, o.ordered_at,
       o.channel, o.status,
       SUM(l.qty)                AS items,
       SUM(l.qty * l.unit_price) AS total
FROM   book_order o
JOIN   order_line l ON l.order_id = o.order_id
GROUP  BY o.order_id;

SELECT channel, COUNT(*) AS orders,
       ROUND(AVG(items), 2) AS avg_items,
       ROUND(AVG(total), 2) AS avg_value
FROM   v_order_totals
WHERE  status = 'COMPLETED' AND ordered_at >= '2026-01-01'
GROUP  BY channel
ORDER  BY channel;
-- Why: The view hides the JOIN and SUM: later queries (and question 14) just use
-- v_order_totals. GROUP BY o.order_id is enough because it is the primary key.
--
-- Output:
--   CREATE VIEW
--    channel | orders | avg_items | avg_value
--   ---------+--------+-----------+-----------
--    STORE   |   3546 |      2.15 |   2082.57
--    ONLINE  |   1614 |      2.13 |   2043.30
--   (2 rows)

-- -------------------------------------------------------------------------------
-- 14. Build a materialized view mv_branch_month (branch_id, month, orders, revenue)
--     on top of v_order_totals. Show November 2026's top 5 branches, then refresh
--     it without blocking readers.
DROP MATERIALIZED VIEW IF EXISTS mv_branch_month;   -- lets you run this twice

CREATE MATERIALIZED VIEW mv_branch_month AS
SELECT branch_id, date_trunc('month', ordered_at)::date AS month,
       COUNT(*) AS orders, SUM(total) AS revenue
FROM   v_order_totals
WHERE  status = 'COMPLETED'
GROUP  BY branch_id, month;

CREATE UNIQUE INDEX ON mv_branch_month (branch_id, month);

SELECT b.name AS branch, m.orders, m.revenue
FROM   mv_branch_month m
JOIN   branch b ON b.branch_id = m.branch_id
WHERE  m.month = '2026-11-01'
ORDER  BY m.revenue DESC
LIMIT  5;

REFRESH MATERIALIZED VIEW CONCURRENTLY mv_branch_month;
-- Why: The MV saves 380 summary rows, so reports stop re-adding 23,000 order lines.
-- CONCURRENTLY lets people keep reading during the refresh, but needs a UNIQUE index.
--
-- Output:
--   DROP MATERIALIZED VIEW
--   SELECT 380
--   CREATE INDEX
--     branch   | orders |  revenue
--   -----------+--------+-----------
--    New Road  |     87 | 187220.00
--    Lakeside  |     61 | 133025.00
--    Pulchowk  |     66 | 127345.00
--    Thamel    |     67 | 120480.00
--    Baneshwor |     59 | 112080.00
--   (5 rows)
--
--   REFRESH MATERIALIZED VIEW

-- -------------------------------------------------------------------------------
-- 15. Write a function top_books(genre, n) that RETURNS TABLE (title, copies), and
--     use it in FROM: the top 3 Children books, then the top 2 Poetry books.
CREATE OR REPLACE FUNCTION top_books(p_genre TEXT, p_n INT DEFAULT 3)
RETURNS TABLE (title VARCHAR, copies BIGINT)
LANGUAGE sql
AS $$
  SELECT b.title, SUM(l.qty)
  FROM   order_line l
  JOIN   book_order o ON o.order_id = l.order_id
  JOIN   book b       ON b.book_id  = l.book_id
  JOIN   genre g      ON g.genre_id = b.genre_id
  WHERE  o.status = 'COMPLETED' AND g.name = p_genre
  GROUP  BY b.book_id, b.title
  ORDER  BY 2 DESC
  LIMIT  p_n;
$$;

SELECT * FROM top_books('Children');
SELECT * FROM top_books('Poetry', 2);
-- Why: A set-returning function works like a table with parameters. p_n has a DEFAULT,
-- so top_books('Children') means 3. SUM of INT gives BIGINT, which is why copies is
-- BIGINT.
--
-- Output:
--   CREATE FUNCTION
--               title             | copies
--   ------------------------------+--------
--    Sanu and the Happy Dolphin   |    685
--    Sanu and the Brave Red Panda |    484
--    Raju and the Happy Tiger     |    209
--   (3 rows)
--
--           title        | copies
--   ---------------------+--------
--    Saathi Ka Kabita    |     37
--    Verses of the River |     27
--   (2 rows)

-- -------------------------------------------------------------------------------
-- 16. Fix the mistake from question 10: add the missing payments as CASH with ONE
--     INSERT ... SELECT, see the new rows with RETURNING, check, then ROLLBACK
--     (pretend the manager said no).
BEGIN;
INSERT INTO payment (order_id, method, amount, paid_at)
SELECT o.order_id, 'CASH', SUM(l.qty * l.unit_price), o.ordered_at
FROM   book_order o
JOIN   order_line l ON l.order_id = o.order_id
WHERE  o.status = 'COMPLETED'
  AND  NOT EXISTS (SELECT 1 FROM payment p WHERE p.order_id = o.order_id)
GROUP  BY o.order_id
ORDER  BY o.order_id
RETURNING payment_id, order_id, amount;

SELECT COUNT(*) AS still_unpaid
FROM   book_order o
WHERE  o.status = 'COMPLETED'
  AND  NOT EXISTS (SELECT 1 FROM payment p WHERE p.order_id = o.order_id);

ROLLBACK;     -- run the check again now: 6 again
-- Why: INSERT ... SELECT adds many rows at once and RETURNING shows the ids it got.
-- Inside the transaction the check says 0; after ROLLBACK the payments are gone. COMMIT
-- would keep them.
--
-- Output:
--   BEGIN
--    payment_id | order_id | amount
--   ------------+----------+---------
--         13395 |     2241 | 3310.00
--         13396 |     4967 | 4675.00
--         13397 |     6275 |  495.00
--         13398 |     9381 | 1550.00
--         13399 |    12202 | 5390.00
--         13400 |    12601 |  477.00
--   (6 rows)
--
--   INSERT 0 6
--    still_unpaid
--   --------------
--               0
--   (1 row)
--
--   ROLLBACK
