-- ===============================================================================
--  SAJILO BOOKS (PostgreSQL) : MODEL ANSWERS
--  Try every question yourself first, then compare. Different SQL can also be right:
--  compare the ROWS, not the spelling.
--  Run on a freshly loaded sajilo_books (run sajilo_books_pg.sql again to reset):
--  answers 9 and 10 change data on purpose.
--  The output under each answer is what PostgreSQL printed (psql).
-- ===============================================================================

-- -------------------------------------------------------------------------------
-- 1. How many books are there in each genre? Show the genre name and the count,
--    and include genres that have no books yet.
SELECT g.name AS genre, COUNT(b.book_id) AS books
FROM   genre g
LEFT   JOIN book b ON b.genre_id = g.genre_id
GROUP  BY g.genre_id, g.name
ORDER  BY books DESC, genre;
-- Why: LEFT JOIN keeps Travel; COUNT(b.book_id) counts only real matches, so Travel shows 0.
--
-- Output:
--          genre       | books
--   -------------------+-------
--    Nepali Literature |     4
--    Children          |     3
--    Business          |     2
--    Science           |     2
--    Fiction           |     1
--    Travel            |     0
--   (6 rows)

-- -------------------------------------------------------------------------------
-- 2. For 2026 only, how much was paid with each payment method? Largest total first.
SELECT method, SUM(amount) AS total_paid
FROM   payment
WHERE  paid_at >= '2026-01-01' AND paid_at < '2027-01-01'
GROUP  BY method
ORDER  BY total_paid DESC;
-- Why: A half-open date range catches all of 31 December. EXTRACT(YEAR FROM paid_at) = 2026 also works.
--
-- Output:
--    method | total_paid
--   --------+------------
--    CARD   |    7798.00
--    CASH   |    3250.00
--    KHALTI |    3150.00
--    ESEWA  |    2690.00
--   (4 rows)

-- -------------------------------------------------------------------------------
-- 3. Which 3 members spent the most on COMPLETED orders? Show name and total spent.
SELECT m.full_name, SUM(l.qty * l.unit_price) AS total_spent
FROM   member m
JOIN   book_order o ON o.member_id = m.member_id
JOIN   order_line l ON l.order_id  = o.order_id
WHERE  o.status = 'COMPLETED'
GROUP  BY m.member_id, m.full_name
ORDER  BY total_spent DESC
LIMIT  3;
-- Why: Spend = quantity x price on the order lines. status is an ENUM type, compared like text.
--
-- Output:
--     full_name   | total_spent
--   --------------+-------------
--    Chiran Joshi |     8099.00
--    Gokul Bista  |     7250.00
--    Ishani Rana  |     4649.00
--   (3 rows)

-- -------------------------------------------------------------------------------
-- 4. List every member of staff who manages someone, with their branch name and
--    the size of their team (staff whose manager_id points to them).
SELECT mgr.full_name AS manager, b.name AS branch, COUNT(s.staff_id) AS team_size
FROM   staff mgr
JOIN   branch b ON b.branch_id  = mgr.branch_id
JOIN   staff s  ON s.manager_id = mgr.staff_id
GROUP  BY mgr.staff_id, mgr.full_name, b.name
ORDER  BY team_size DESC, manager;
-- Why: A self join: staff appears twice, as mgr and as s. Mina Rai manages nobody yet, so the inner join drops her.
--
-- Output:
--       manager     |  branch  | team_size
--   ----------------+----------+-----------
--    Anita Shrestha | New Road |         4
--    Bikash Thapa   | New Road |         3
--    Rajesh KC      | Lakeside |         2
--    Sunita Gurung  | Pulchowk |         1
--   (4 rows)

-- -------------------------------------------------------------------------------
-- 5. Which members have never placed an order? Show how many, then list them.
SELECT COUNT(*) AS never_ordered
FROM   member m
LEFT   JOIN book_order o ON o.member_id = m.member_id
WHERE  o.order_id IS NULL;

SELECT m.member_id, m.full_name, m.joined_on
FROM   member m
WHERE  NOT EXISTS (SELECT 1 FROM book_order o WHERE o.member_id = m.member_id)
ORDER  BY m.member_id;
-- Why: Two spellings of the same anti-join. Avoid NOT IN here: book_order.member_id contains NULLs (walk-ins).
--
-- Output:
--    never_ordered
--   ---------------
--                3
--   (1 row)
--    member_id |   full_name    | joined_on
--   -----------+----------------+------------
--            6 | Fulmaya Tamang | 2021-03-15
--            8 | Hira Sapkota   | 2025-12-01
--           10 | Jeevan Thakuri | 2020-02-02
--   (3 rows)

-- -------------------------------------------------------------------------------
-- 6. For each member tier: number of members and average points (1 decimal),
--    in the order SILVER, GOLD, PLATINUM.
SELECT tier, COUNT(*) AS members, ROUND(AVG(points), 1) AS avg_points
FROM   member
GROUP  BY tier
ORDER  BY tier;
-- Why: ORDER BY on an ENUM type follows the order in CREATE TYPE, not A to Z. (MySQL would need FIELD().)
--
-- Output:
--      tier   | members | avg_points
--   ----------+---------+------------
--    SILVER   |       5 |       40.0
--    GOLD     |       3 |      806.7
--    PLATINUM |       2 |     2065.0
--   (3 rows)

-- -------------------------------------------------------------------------------
-- 7. The 5 best-selling books (copies on COMPLETED orders), with title and copies.
SELECT b.title, SUM(l.qty) AS copies_sold
FROM   order_line l
JOIN   book_order o ON o.order_id = l.order_id
JOIN   book b       ON b.book_id  = l.book_id
WHERE  o.status = 'COMPLETED'
GROUP  BY b.book_id, b.title
ORDER  BY copies_sold DESC, b.title
LIMIT  5;
-- Why: Three books sold 3 copies (Seto Dharti too). The second sort column decides who makes the top 5.
--
-- Output:
--                     title                   | copies_sold
--   ------------------------------------------+-------------
--    The Gruffalo                             |           7
--    Atomic Habits                            |           5
--    Palpasa Cafe                             |           4
--    Cosmos                                   |           3
--    Harry Potter and the Philosopher's Stone |           3
--   (5 rows)

-- -------------------------------------------------------------------------------
-- 8. For each branch: number of COMPLETED orders and their value in 2026,
--    including a branch with no orders at all.
SELECT br.name AS branch,
       COUNT(DISTINCT o.order_id)             AS completed_2026,
       COALESCE(SUM(l.qty * l.unit_price), 0) AS value_2026
FROM   branch br
LEFT   JOIN book_order o ON o.branch_id = br.branch_id
                        AND o.status = 'COMPLETED'
                        AND o.ordered_at >= '2026-01-01'
                        AND o.ordered_at <  '2027-01-01'
LEFT   JOIN order_line l ON l.order_id = o.order_id
GROUP  BY br.branch_id, br.name
ORDER  BY value_2026 DESC;
-- Why: The filters sit in ON, so Bhanu Chowk keeps its row with 0. COUNT(DISTINCT …) because one order has several lines.
--
-- Output:
--      branch    | completed_2026 | value_2026
--   -------------+----------------+------------
--    New Road    |              3 |    6600.00
--    Lakeside    |              3 |    5699.00
--    Pulchowk    |              3 |    4589.00
--    Bhanu Chowk |              0 |          0
--   (4 rows)

-- -------------------------------------------------------------------------------
-- 9. Raise the price of every Children book by 10 % and SEE the new prices
--    in the same statement (RETURNING).
BEGIN;
UPDATE book
SET    price = ROUND(price * 1.10, 2)
WHERE  genre_id = (SELECT genre_id FROM genre WHERE name = 'Children')
RETURNING title, price;
COMMIT;
-- Why: RETURNING is PostgreSQL: the UPDATE hands back the changed rows. In MySQL you need a second SELECT.
--
-- Output:
--   BEGIN
--                     title                   |  price
--   ------------------------------------------+---------
--    The Gruffalo                             |  605.00
--    Matilda                                  |  770.00
--    Harry Potter and the Philosopher's Stone | 1155.00
--   (3 rows)
--   UPDATE 3
--   COMMIT

-- -------------------------------------------------------------------------------
-- 10. Move 3 copies of 'Palpasa Cafe' from New Road to Lakeside in ONE transaction
--     and COMMIT. Then try the same move again, but ROLLBACK, and prove nothing changed.
SELECT br.name, s.copies FROM stock s JOIN branch br USING (branch_id)
WHERE  s.book_id = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe')
  AND  br.name IN ('New Road', 'Lakeside') ORDER BY br.name;      -- before

BEGIN;
UPDATE stock SET copies = copies - 3
WHERE  branch_id = (SELECT branch_id FROM branch WHERE name = 'New Road')
  AND  book_id   = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe');
UPDATE stock SET copies = copies + 3
WHERE  branch_id = (SELECT branch_id FROM branch WHERE name = 'Lakeside')
  AND  book_id   = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe');
COMMIT;

SELECT br.name, s.copies FROM stock s JOIN branch br USING (branch_id)
WHERE  s.book_id = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe')
  AND  br.name IN ('New Road', 'Lakeside') ORDER BY br.name;      -- after COMMIT

BEGIN;
UPDATE stock SET copies = copies - 3
WHERE  branch_id = (SELECT branch_id FROM branch WHERE name = 'New Road')
  AND  book_id   = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe');
UPDATE stock SET copies = copies + 3
WHERE  branch_id = (SELECT branch_id FROM branch WHERE name = 'Lakeside')
  AND  book_id   = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe');
ROLLBACK;

SELECT br.name, s.copies FROM stock s JOIN branch br USING (branch_id)
WHERE  s.book_id = (SELECT book_id FROM book WHERE title = 'Palpasa Cafe')
  AND  br.name IN ('New Road', 'Lakeside') ORDER BY br.name;      -- after ROLLBACK
-- Why: Both UPDATEs or neither: a move that removed 3 copies but never added them would lose stock.
--
-- Output:
--      name   | copies
--   ----------+--------
--    Lakeside |      6
--    New Road |     12
--   (2 rows)
--   BEGIN
--   UPDATE 1
--   UPDATE 1
--   COMMIT
--      name   | copies
--   ----------+--------
--    Lakeside |      9
--    New Road |      9
--   (2 rows)
--   BEGIN
--   UPDATE 1
--   UPDATE 1
--   ROLLBACK
--      name   | copies
--   ----------+--------
--    Lakeside |      9
--    New Road |      9
--   (2 rows)

-- -------------------------------------------------------------------------------
-- 11. Create a view v_member_spend: member name, number of COMPLETED orders,
--     total spent. Query it.
CREATE OR REPLACE VIEW v_member_spend AS
SELECT m.full_name,
       COUNT(DISTINCT o.order_id)             AS completed_orders,
       COALESCE(SUM(l.qty * l.unit_price), 0) AS total_spent
FROM   member m
LEFT   JOIN book_order o ON o.member_id = m.member_id AND o.status = 'COMPLETED'
LEFT   JOIN order_line l ON l.order_id  = o.order_id
GROUP  BY m.member_id, m.full_name;

SELECT * FROM v_member_spend ORDER BY total_spent DESC, full_name;
-- Why: The view stores the query, not the rows. Members with no completed orders show 0.
--
-- Output:
--   CREATE VIEW
--      full_name    | completed_orders | total_spent
--   ----------------+------------------+-------------
--    Chiran Joshi   |                3 |     8099.00
--    Gokul Bista    |                3 |     7250.00
--    Ishani Rana    |                2 |     4649.00
--    Aarav Sharma   |                3 |     4310.00
--    Deepa Ghimire  |                2 |     1900.00
--    Eshan Maharjan |                1 |     1250.00
--    Bina Lama      |                1 |     1100.00
--    Fulmaya Tamang |                0 |           0
--    Hira Sapkota   |                0 |           0
--    Jeevan Thakuri |                0 |           0
--   (10 rows)

-- -------------------------------------------------------------------------------
-- 12. Inside a transaction, CREATE a table, then ROLLBACK. Does the table still exist?
--     (Compare with MySQL.)
BEGIN;
CREATE TABLE shelf (shelf_id INT PRIMARY KEY, label TEXT);
INSERT INTO shelf VALUES (1, 'Window display');
ROLLBACK;

SELECT to_regclass('shelf') AS shelf_table;   -- NULL = no such table
-- Why: In PostgreSQL even CREATE TABLE can be rolled back. In MySQL, CREATE TABLE commits at once, so the table would stay.
--
-- Output:
--   BEGIN
--   CREATE TABLE
--   INSERT 0 1
--   ROLLBACK
--    shelf_table
--   -------------
--    NULL
--   (1 row)
