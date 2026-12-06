-- ===============================================================================
--  SAJILO BOOKS  (PostgreSQL practice database)
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  A small, FICTIONAL bookshop chain: 4 branches, 11 staff, 6 genres, 12 books,
--  10 members, 21 orders. Every name, e-mail and amount here is made up.
--
--  HOW TO LOAD (PostgreSQL 15 or newer)
--    psql   : CREATE DATABASE sajilo_books;   \c sajilo_books   \i path/to/sajilo_books_pg.sql
--             (or in a terminal: psql -U postgres -h localhost -d sajilo_books -f sajilo_books_pg.sql)
--    DBeaver: create the database sajilo_books, open this file in a SQL editor connected
--             to it, then Execute SQL Script (Alt+X).
--  Safe to run again: it drops and rebuilds its own tables and types first.
--  This file is PostgreSQL only. It will NOT run in MySQL (that is the point!).
-- ===============================================================================

DROP TABLE IF EXISTS payment, order_line, book_order, member, stock, book, genre, staff, branch CASCADE;
DROP TYPE  IF EXISTS member_tier, order_status, pay_method;

-- ---------------------------------------------------------------- types
CREATE TYPE member_tier  AS ENUM ('SILVER', 'GOLD', 'PLATINUM');
CREATE TYPE order_status AS ENUM ('PENDING', 'COMPLETED', 'CANCELLED');
CREATE TYPE pay_method   AS ENUM ('CASH', 'CARD', 'ESEWA', 'KHALTI');

-- ---------------------------------------------------------------- tables
CREATE TABLE branch (
  branch_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  branch_code  VARCHAR(8)  NOT NULL UNIQUE,
  name         VARCHAR(60) NOT NULL,
  city         VARCHAR(40) NOT NULL,
  opened_on    DATE        NOT NULL
);

CREATE TABLE staff (
  staff_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  full_name    VARCHAR(60)   NOT NULL,
  job_title    VARCHAR(30)   NOT NULL,
  branch_id    INT           NOT NULL REFERENCES branch (branch_id),
  manager_id   INT           REFERENCES staff (staff_id),          -- points to another staff row
  salary       NUMERIC(10,2) NOT NULL CHECK (salary > 0),
  hired_on     DATE          NOT NULL
);

CREATE TABLE genre (
  genre_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name         VARCHAR(40) NOT NULL UNIQUE
);

CREATE TABLE book (
  book_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  isbn         CHAR(13)     NOT NULL UNIQUE,
  title        VARCHAR(120) NOT NULL,
  author       VARCHAR(80)  NOT NULL,
  genre_id     INT          NOT NULL REFERENCES genre (genre_id),
  price        NUMERIC(8,2) NOT NULL CHECK (price > 0),
  in_print     BOOLEAN      NOT NULL DEFAULT TRUE
);

CREATE TABLE stock (
  branch_id    INT NOT NULL REFERENCES branch (branch_id),
  book_id      INT NOT NULL REFERENCES book (book_id),
  copies       INT NOT NULL CHECK (copies >= 0),
  PRIMARY KEY (branch_id, book_id)
);

CREATE TABLE member (
  member_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  full_name    VARCHAR(60)  NOT NULL,
  email        VARCHAR(100) UNIQUE,
  tier         member_tier  NOT NULL DEFAULT 'SILVER',
  points       INT          NOT NULL DEFAULT 0 CHECK (points >= 0),
  joined_on    DATE         NOT NULL
);

CREATE TABLE book_order (                                         -- "order" is a reserved word
  order_id     INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  member_id    INT          REFERENCES member (member_id),        -- NULL = walk-in customer
  branch_id    INT          NOT NULL REFERENCES branch (branch_id),
  ordered_at   TIMESTAMP    NOT NULL,
  status       order_status NOT NULL DEFAULT 'PENDING'
);

CREATE TABLE order_line (
  order_id     INT          NOT NULL REFERENCES book_order (order_id) ON DELETE CASCADE,
  book_id      INT          NOT NULL REFERENCES book (book_id),
  qty          INT          NOT NULL CHECK (qty > 0),
  unit_price   NUMERIC(8,2) NOT NULL,
  PRIMARY KEY (order_id, book_id)
);

CREATE TABLE payment (
  payment_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id     INT           NOT NULL REFERENCES book_order (order_id) ON DELETE CASCADE,
  method       pay_method    NOT NULL,
  amount       NUMERIC(10,2) NOT NULL CHECK (amount > 0),
  paid_at      TIMESTAMP     NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------- data
INSERT INTO branch (branch_code, name, city, opened_on) VALUES
  ('KTM-01', 'New Road',  'Kathmandu', '2018-06-01'),
  ('LTP-01', 'Pulchowk',  'Lalitpur',  '2020-09-15'),
  ('PKR-01', 'Lakeside',  'Pokhara',   '2021-04-10'),
  ('DHR-01', 'Bhanu Chowk', 'Dharan',  '2026-02-01');

INSERT INTO staff (full_name, job_title, branch_id, manager_id, salary, hired_on) VALUES
  ('Anita Shrestha',   'General Manager', 1, NULL, 150000, '2018-05-01'),
  ('Bikash Thapa',     'Branch Manager',  1, 1,     90000, '2019-01-15'),
  ('Sunita Gurung',    'Branch Manager',  2, 1,     88000, '2020-09-01'),
  ('Rajesh KC',        'Branch Manager',  3, 1,     85000, '2021-03-20'),
  ('Mina Rai',         'Branch Manager',  4, 1,     80000, '2026-01-10'),
  ('Prakash Adhikari', 'Sales Assistant', 1, 2,     38000, '2022-05-20'),
  ('Sarita Magar',     'Cashier',         1, 2,     36000, '2023-02-11'),
  ('Dipesh Karki',     'Sales Assistant', 1, 2,     37000, '2024-08-05'),
  ('Asmita Tamang',    'Cashier',         2, 3,     35500, '2023-09-01'),
  ('Roshan Bhandari',  'Sales Assistant', 3, 4,     36500, '2022-11-14'),
  ('Kabita Poudel',    'Cashier',         3, 4,     35000, '2025-06-30');

INSERT INTO genre (name) VALUES
  ('Fiction'), ('Nepali Literature'), ('Science'), ('Children'), ('Business'), ('Travel');

INSERT INTO book (isbn, title, author, genre_id, price, in_print) VALUES
  ('9789937000011', 'Palpasa Cafe',                             'Narayan Wagle',        2,  650, TRUE),
  ('9789937000028', 'Seto Dharti',                              'Amar Neupane',         2,  595, TRUE),
  ('9789937000035', 'Muna Madan',                               'Laxmi Prasad Devkota', 2,  250, TRUE),
  ('9780000000041', 'The Alchemist',                            'Paulo Coelho',         1,  799, TRUE),
  ('9780000000058', 'Atomic Habits',                            'James Clear',          5, 1250, TRUE),
  ('9780000000065', 'Rich Dad Poor Dad',                        'Robert Kiyosaki',      5,  899, TRUE),
  ('9780000000072', 'A Brief History of Time',                  'Stephen Hawking',      3, 1100, TRUE),
  ('9780000000089', 'Cosmos',                                   'Carl Sagan',           3, 1350, FALSE),
  ('9780000000096', 'The Gruffalo',                             'Julia Donaldson',      4,  550, TRUE),
  ('9780000000102', 'Matilda',                                  'Roald Dahl',           4,  700, TRUE),
  ('9780000000119', 'Harry Potter and the Philosopher''s Stone', 'J. K. Rowling',        4, 1050, TRUE),
  ('9789937000127', 'Karnali Blues',                            'Buddhisagar',          2,  625, TRUE);

INSERT INTO stock (branch_id, book_id, copies) VALUES
  (1, 1, 12), (1, 2, 8), (1, 3, 15), (1, 4, 6), (1, 5, 10), (1, 6, 4), (1, 7, 3), (1, 8, 2),
  (1, 9, 9), (1, 11, 7), (1, 12, 11),
  (2, 1, 5), (2, 2, 6), (2, 5, 7), (2, 6, 3), (2, 9, 4), (2, 10, 6), (2, 11, 5),
  (3, 1, 6), (3, 2, 4), (3, 4, 3), (3, 5, 5), (3, 7, 2), (3, 8, 1), (3, 9, 6), (3, 12, 4),
  (4, 1, 3), (4, 3, 5), (4, 9, 2);

INSERT INTO member (full_name, email, tier, points, joined_on) VALUES
  ('Aarav Sharma',    'aarav@example.com',   'GOLD',      820, '2021-05-10'),
  ('Bina Lama',       'bina@example.com',    'SILVER',    140, '2023-02-18'),
  ('Chiran Joshi',    'chiran@example.com',  'PLATINUM', 2350, '2019-11-02'),
  ('Deepa Ghimire',   NULL,                  'SILVER',     60, '2024-07-21'),
  ('Eshan Maharjan',  'eshan@example.com',   'GOLD',      990, '2022-01-09'),
  ('Fulmaya Tamang',  'fulmaya@example.com', 'SILVER',      0, '2021-03-15'),
  ('Gokul Bista',     'gokul@example.com',   'PLATINUM', 1780, '2020-08-30'),
  ('Hira Sapkota',    'hira@example.com',    'SILVER',      0, '2025-12-01'),
  ('Ishani Rana',     'ishani@example.com',  'GOLD',      610, '2023-06-12'),
  ('Jeevan Thakuri',  NULL,                  'SILVER',      0, '2020-02-02');

INSERT INTO book_order (member_id, branch_id, ordered_at, status) VALUES
  (1,    1, '2025-01-14 10:20', 'COMPLETED'),   --  1
  (3,    1, '2025-02-03 15:05', 'COMPLETED'),   --  2
  (2,    2, '2025-03-22 11:40', 'COMPLETED'),   --  3
  (NULL, 1, '2025-04-10 17:15', 'COMPLETED'),   --  4  walk-in
  (5,    3, '2025-05-05 12:00', 'CANCELLED'),   --  5
  (7,    2, '2025-06-18 14:30', 'COMPLETED'),   --  6
  (1,    3, '2025-08-09 09:50', 'COMPLETED'),   --  7
  (9,    1, '2025-10-27 16:10', 'COMPLETED'),   --  8
  (4,    2, '2025-12-12 13:25', 'COMPLETED'),   --  9
  (3,    3, '2026-01-08 11:05', 'COMPLETED'),   -- 10
  (7,    1, '2026-01-30 18:45', 'COMPLETED'),   -- 11
  (5,    2, '2026-02-14 10:30', 'COMPLETED'),   -- 12
  (NULL, 3, '2026-03-03 15:00', 'COMPLETED'),   -- 13 walk-in
  (2,    1, '2026-03-29 12:15', 'CANCELLED'),   -- 14
  (9,    2, '2026-05-17 17:40', 'COMPLETED'),   -- 15
  (3,    1, '2026-06-21 11:55', 'COMPLETED'),   -- 16
  (1,    2, '2026-08-02 14:05', 'COMPLETED'),   -- 17
  (5,    3, '2026-09-11 16:30', 'PENDING'),     -- 18
  (7,    3, '2026-10-19 10:10', 'COMPLETED'),   -- 19
  (4,    1, '2026-11-05 13:45', 'COMPLETED'),   -- 20
  (9,    1, '2026-11-20 18:20', 'PENDING');     -- 21

INSERT INTO order_line (order_id, book_id, qty, unit_price) VALUES
  (1, 1, 1, 650), (1, 5, 1, 1250),
  (2, 7, 1, 1100), (2, 8, 1, 1350),
  (3, 9, 2, 550),
  (4, 4, 1, 799),
  (5, 6, 1, 899),
  (6, 11, 2, 1050), (6, 10, 1, 700),
  (7, 12, 1, 625), (7, 2, 1, 595),
  (8, 5, 2, 1250),
  (9, 3, 1, 250),
  (10, 8, 1, 1350), (10, 7, 1, 1100), (10, 4, 1, 799),
  (11, 1, 2, 650), (11, 12, 2, 625),
  (12, 10, 1, 700), (12, 9, 1, 550),
  (13, 9, 1, 550),
  (14, 11, 1, 1050),
  (15, 6, 1, 899), (15, 5, 1, 1250),
  (16, 11, 1, 1050), (16, 8, 1, 1350),
  (17, 2, 2, 595),
  (18, 7, 1, 1100),
  (19, 5, 1, 1250), (19, 1, 1, 650),
  (20, 9, 3, 550),
  (21, 4, 2, 799);

INSERT INTO payment (order_id, method, amount, paid_at) VALUES
  ( 1, 'CARD',   1900.00, '2025-01-14 10:22'),
  ( 2, 'ESEWA',  2450.00, '2025-02-03 15:07'),
  ( 3, 'CASH',   1100.00, '2025-03-22 11:41'),
  ( 4, 'CASH',    799.00, '2025-04-10 17:16'),
  ( 6, 'KHALTI', 2800.00, '2025-06-18 14:33'),
  ( 7, 'CARD',   1220.00, '2025-08-09 09:52'),
  ( 8, 'ESEWA',  2500.00, '2025-10-27 16:12'),
  ( 9, 'CASH',    250.00, '2025-12-12 13:26'),
  (10, 'CARD',   3249.00, '2026-01-08 11:08'),
  (11, 'ESEWA',  1500.00, '2026-01-30 18:47'),
  (11, 'CASH',   1050.00, '2026-01-30 18:48'),
  (12, 'KHALTI', 1250.00, '2026-02-14 10:31'),
  (13, 'CASH',    550.00, '2026-03-03 15:01'),
  (15, 'CARD',   2149.00, '2026-05-17 17:43'),
  (16, 'CARD',   2400.00, '2026-06-21 11:58'),
  (17, 'ESEWA',  1190.00, '2026-08-02 14:06'),
  (19, 'KHALTI', 1900.00, '2026-10-19 10:12'),
  (20, 'CASH',   1650.00, '2026-11-05 13:46');

-- ---------------------------------------------------------------- check: you should see these counts
SELECT 'branch' AS table_name, COUNT(*) AS row_count FROM branch
UNION ALL SELECT 'staff',      COUNT(*) FROM staff
UNION ALL SELECT 'genre',      COUNT(*) FROM genre
UNION ALL SELECT 'book',       COUNT(*) FROM book
UNION ALL SELECT 'stock',      COUNT(*) FROM stock
UNION ALL SELECT 'member',     COUNT(*) FROM member
UNION ALL SELECT 'book_order', COUNT(*) FROM book_order
UNION ALL SELECT 'order_line', COUNT(*) FROM order_line
UNION ALL SELECT 'payment',    COUNT(*) FROM payment;

-- ===============================================================================
--  PRACTICE: write a query for each question below. Answers: practice_answers.sql
--
--   1. How many books are there in each genre? Show the genre name and the count,
--      and include genres that have no books yet.
--   2. For 2026 only, how much was paid with each payment method? Largest total first.
--   3. Which 3 members spent the most on COMPLETED orders? Show name and total spent.
--   4. List every member of staff who manages someone, with their branch name and
--      the size of their team (staff whose manager_id points to them).
--   5. Which members have never placed an order? Show how many, then list them.
--   6. For each member tier: number of members and average points (1 decimal),
--      in the order SILVER, GOLD, PLATINUM.
--   7. The 5 best-selling books (copies on COMPLETED orders), with title and copies.
--   8. For each branch: number of COMPLETED orders and their value in 2026,
--      including a branch with no orders at all.
--   9. Raise the price of every Children book by 10 % and SEE the new prices
--      in the same statement (RETURNING).
--  10. Move 3 copies of 'Palpasa Cafe' from New Road to Lakeside in ONE transaction
--      and COMMIT. Then try the same move again, but ROLLBACK, and prove nothing changed.
--  11. Create a view v_member_spend: member name, number of COMPLETED orders,
--      total spent. Query it.
--  12. Inside a transaction, CREATE a table, then ROLLBACK. Does the table still exist?
--      (Compare with MySQL.)
-- ===============================================================================
