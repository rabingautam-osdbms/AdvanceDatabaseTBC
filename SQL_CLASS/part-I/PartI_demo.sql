-- ===============================================================================
--  PART I · Design it, build it, prove it : every demo from the slides, in order
--  Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  BEFORE YOU START
--    1. Load SajiloBank_Practice_DB.sql   (creates sajilo_practice)
--    2. Load kirana_demo.sql              (creates kirana_demo: the 3NF bill example)
--
--  HOW TO RUN
--    * Workbench: put the cursor on one statement and press Ctrl+Enter, slide by slide.
--    * Some statements FAIL ON PURPOSE (marked "expect ERROR ..."). Running the whole
--      file at once stops at the first of them, unless you use the command line with
--      --force:   mysql -u root -p --force < PartI_demo.sql
--    * Every change is undone at the end (or rolled back), so the databases stay as loaded.
-- ===============================================================================

USE sajilo_practice;

-- ---------------------------------------------------------------- slide 3 · set-up
SELECT DATABASE() AS current_db,
       CURRENT_USER()  AS logged_in_as,
       @@autocommit    AS autocommit;
SELECT VERSION();          -- needs 8.0.16 or later for CHECK constraints

-- ---------------------------------------------------------------- slide 14 · prove the 3NF design
SELECT b.bill_no, br.branch_name, c.cashier_name,
       GROUP_CONCAT(p.product_name ORDER BY l.product_code
                    SEPARATOR ';') AS products,
       GROUP_CONCAT(l.qty ORDER BY l.product_code
                    SEPARATOR ';') AS qtys
FROM   kirana_demo.bill b
JOIN   kirana_demo.branch    br ON br.branch_code = b.branch_code
JOIN   kirana_demo.cashier   c  ON c.cashier_id   = b.cashier_id
JOIN   kirana_demo.bill_line l  ON l.bill_no      = b.bill_no
JOIN   kirana_demo.product   p  ON p.product_code = l.product_code
GROUP  BY b.bill_no;

-- ---------------------------------------------------------------- slide 15 · after an import
SHOW FULL TABLES;

-- ---------------------------------------------------------------- slide 16 · exact count vs estimate
SELECT 'customer' AS table_name,
       (SELECT COUNT(*) FROM customer) AS exact_rows,
       (SELECT table_rows FROM information_schema.tables
        WHERE  table_schema = 'sajilo_practice'
          AND  table_name   = 'customer') AS estimate
UNION ALL
SELECT 'account', (SELECT COUNT(*) FROM account),
       (SELECT table_rows FROM information_schema.tables
        WHERE table_schema = 'sajilo_practice' AND table_name = 'account')
UNION ALL
SELECT 'txn', (SELECT COUNT(*) FROM txn),
       (SELECT table_rows FROM information_schema.tables
        WHERE table_schema = 'sajilo_practice' AND table_name = 'txn');

-- ---------------------------------------------------------------- slides 17-18 · backup and restore
-- These run in a TERMINAL, not here (PowerShell: wrap the '<' line in cmd /c "...").
--   mysqldump -u root -p --single-transaction --routines --triggers --events --set-gtid-purged=OFF sajilo_practice > sajilo_practice_backup.sql
--   mysql -u root -p -e "CREATE DATABASE sajilo_restore_demo"
--   mysql -u root -p sajilo_restore_demo < sajilo_practice_backup.sql
-- Then prove it (works only after the restore above):
-- SELECT 'customer' AS table_name,
--   (SELECT COUNT(*) FROM sajilo_practice.customer)     AS original,
--   (SELECT COUNT(*) FROM sajilo_restore_demo.customer) AS restored
-- UNION ALL
-- SELECT 'account',
--   (SELECT COUNT(*) FROM sajilo_practice.account),
--   (SELECT COUNT(*) FROM sajilo_restore_demo.account)
-- UNION ALL
-- SELECT 'txn',
--   (SELECT COUNT(*) FROM sajilo_practice.txn),
--   (SELECT COUNT(*) FROM sajilo_restore_demo.txn);
-- CHECKSUM TABLE sajilo_practice.txn, sajilo_restore_demo.txn;

-- ---------------------------------------------------------------- slide 20 · find the constraints
SELECT constraint_type,
       COUNT(*) AS how_many,
       MIN(CONCAT(table_name, '.', constraint_name)) AS example
FROM   information_schema.table_constraints
WHERE  table_schema = 'sajilo_practice'
GROUP  BY constraint_type;

SELECT table_name, column_name, column_default, is_nullable
FROM   information_schema.columns
WHERE  table_schema = 'sajilo_practice'
  AND  column_default IS NOT NULL
ORDER  BY table_name, ordinal_position;

SHOW CREATE TABLE account;

-- ---------------------------------------------------------------- slide 21 · a child table with PK, FK, CHECK, DEFAULT
DROP TABLE IF EXISTS card_dispute;
CREATE TABLE card_dispute (
  dispute_id      INT UNSIGNED    NOT NULL AUTO_INCREMENT,
  txn_id          BIGINT UNSIGNED NOT NULL,
  dispute_date    DATE            NOT NULL DEFAULT (CURRENT_DATE),
  amount_disputed DECIMAL(15,2)   NOT NULL,
  reason          VARCHAR(200),
  CONSTRAINT pk_card_dispute PRIMARY KEY (dispute_id),
  CONSTRAINT fk_dispute_txn FOREIGN KEY (txn_id)
             REFERENCES txn (txn_id),
  CONSTRAINT chk_dispute_amount CHECK (amount_disputed > 0)
);

INSERT INTO card_dispute (txn_id, amount_disputed, reason)
VALUES (20629, 3750.00, 'ATM did not dispense cash');

SELECT * FROM card_dispute;

-- ---------------------------------------------------------------- slide 22 · make the rules fire
INSERT INTO card_dispute (txn_id, amount_disputed, reason)
VALUES (20629, -50.00, 'negative amount');                 -- expect ERROR 3819 (CHECK)

INSERT INTO card_dispute (txn_id, amount_disputed, reason)
VALUES (999999, 100.00, 'no such transaction');            -- expect ERROR 1452 (FOREIGN KEY)

DELETE FROM branch WHERE branch_code = 'PKR1';             -- expect ERROR 1451 (parent row)

SELECT table_name AS child_table, constraint_name, delete_rule
FROM   information_schema.referential_constraints
WHERE  constraint_schema     = 'sajilo_practice'
  AND  referenced_table_name = 'branch';

DROP TABLE card_dispute;

-- ---------------------------------------------------------------- slide 24 · DDL: ALTER TABLE and CREATE VIEW
SELECT GROUP_CONCAT(column_name ORDER BY ordinal_position) AS card_columns
FROM   information_schema.columns
WHERE  table_schema = 'sajilo_practice' AND table_name = 'card';

ALTER TABLE card ADD COLUMN blocked_on DATE NULL;

SELECT GROUP_CONCAT(column_name ORDER BY ordinal_position) AS card_columns
FROM   information_schema.columns
WHERE  table_schema = 'sajilo_practice' AND table_name = 'card';

SELECT card_no, card_status, blocked_on FROM card LIMIT 2;

CREATE OR REPLACE VIEW vw_below_minimum AS
SELECT b.name AS branch, a.account_no, t.type_name,
       a.balance, t.min_balance
FROM   account a
JOIN   account_type t ON t.type_code = a.type_code
JOIN   branch b       ON b.branch_id = a.branch_id
WHERE  a.status = 'ACTIVE'
  AND  a.balance < t.min_balance;

SELECT * FROM vw_below_minimum ORDER BY balance, account_no LIMIT 4;
SELECT COUNT(*) AS accounts_below_minimum FROM vw_below_minimum;

-- clean-up for slide 24
ALTER TABLE card DROP COLUMN blocked_on;
DROP VIEW vw_below_minimum;

-- ---------------------------------------------------------------- slide 25 · a trigger that writes a log
DROP TRIGGER IF EXISTS trg_salary_log;
DROP TABLE IF EXISTS salary_change_log;

CREATE TABLE salary_change_log (
  log_id      INT UNSIGNED  NOT NULL AUTO_INCREMENT PRIMARY KEY,
  employee_id INT UNSIGNED  NOT NULL,
  old_salary  DECIMAL(10,2) NOT NULL,
  new_salary  DECIMAL(10,2) NOT NULL,
  changed_at  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TRIGGER trg_salary_log
AFTER UPDATE ON employee
FOR EACH ROW
INSERT INTO salary_change_log (employee_id, old_salary, new_salary)
SELECT OLD.employee_id, OLD.salary, NEW.salary
FROM   DUAL
WHERE  OLD.salary <> NEW.salary;

SELECT trigger_name, action_timing, event_manipulation,
       event_object_table
FROM   information_schema.triggers
WHERE  trigger_schema = 'sajilo_practice';

-- ---------------------------------------------------------------- slide 26 · UPDATE by 5 % with before and after
SELECT e.employee_id, e.first_name, e.salary
FROM   employee e
JOIN   branch b ON b.branch_id = e.branch_id
WHERE  b.name = 'Pokhara Lakeside' AND e.role = 'TELLER';   -- before

START TRANSACTION;
UPDATE employee e
JOIN   branch b ON b.branch_id = e.branch_id
SET    e.salary = ROUND(e.salary * 1.05, 2)
WHERE  b.name = 'Pokhara Lakeside' AND e.role = 'TELLER';

SELECT e.employee_id, e.first_name, e.salary
FROM   employee e
JOIN   branch b ON b.branch_id = e.branch_id
WHERE  b.name = 'Pokhara Lakeside' AND e.role = 'TELLER';   -- after

SELECT employee_id, old_salary, new_salary FROM salary_change_log;
COMMIT;

-- clean-up for slides 25-26: drop the trigger first, then put the old salaries back
DROP TRIGGER trg_salary_log;
UPDATE employee e
JOIN   salary_change_log l ON l.employee_id = e.employee_id
SET    e.salary = l.old_salary;
DROP TABLE salary_change_log;

-- ---------------------------------------------------------------- slide 27 · DELETE with RESTRICT (sajilo_practice)
SELECT COUNT(*) AS loans FROM loan
WHERE  status = 'CLOSED' AND disbursed_on < '2024-01-01';
SELECT COUNT(*) AS payments FROM loan_payment
WHERE  loan_id IN (SELECT loan_id FROM loan
       WHERE status = 'CLOSED' AND disbursed_on < '2024-01-01');

START TRANSACTION;
DELETE FROM loan WHERE status = 'CLOSED' AND disbursed_on < '2024-01-01';   -- expect ERROR 1451
DELETE FROM loan_payment
WHERE  loan_id IN (SELECT loan_id FROM loan
       WHERE status = 'CLOSED' AND disbursed_on < '2024-01-01');
DELETE FROM loan WHERE status = 'CLOSED' AND disbursed_on < '2024-01-01';
SELECT COUNT(*) AS loans FROM loan
WHERE  status = 'CLOSED' AND disbursed_on < '2024-01-01';
SELECT COUNT(*) AS payments FROM loan_payment
WHERE  loan_id IN (SELECT loan_id FROM loan
       WHERE status = 'CLOSED' AND disbursed_on < '2024-01-01');
ROLLBACK;                                  -- demo only: in a real task you would COMMIT

-- ---------------------------------------------------------------- slide 27 · DELETE with CASCADE (kirana_demo)
SELECT COUNT(*) AS bills FROM kirana_demo.bill
WHERE  bill_at < '2026-11-03';
SELECT COUNT(*) AS bill_lines FROM kirana_demo.bill_line l
JOIN   kirana_demo.bill b ON b.bill_no = l.bill_no
WHERE  b.bill_at < '2026-11-03';

START TRANSACTION;
DELETE FROM kirana_demo.bill WHERE bill_at < '2026-11-03';   -- "2 rows affected"
SELECT COUNT(*) AS bills FROM kirana_demo.bill WHERE bill_at < '2026-11-03';
SELECT COUNT(*) AS bill_lines FROM kirana_demo.bill_line WHERE bill_no IN ('B1001', 'B1002');
SELECT COUNT(*) AS all_lines FROM kirana_demo.bill_line;
ROLLBACK;

-- ---------------------------------------------------------------- slide 28 · TCL
-- session A: ROLLBACK
START TRANSACTION;
INSERT INTO customer (first_name, last_name, date_of_birth,
                      mobile, issue_district, citizenship_no)
VALUES ('Test', 'Rollback', '2000-01-01',
        '9800000001', 'Kathmandu', 'DEMO-0001');
SELECT customer_id, first_name, last_name
FROM   customer WHERE mobile = '9800000001';
ROLLBACK;
SELECT COUNT(*) AS still_there
FROM   customer WHERE mobile = '9800000001';               -- 0

-- session B: COMMIT
START TRANSACTION;
INSERT INTO customer (first_name, last_name, date_of_birth,
                      mobile, issue_district, citizenship_no)
VALUES ('Test', 'Commit', '2000-01-01',
        '9800000002', 'Kathmandu', 'DEMO-0002');
COMMIT;
SELECT COUNT(*) AS still_there
FROM   customer WHERE mobile = '9800000002';               -- 1

-- session C: a CREATE TABLE commits for you
START TRANSACTION;
INSERT INTO customer (first_name, last_name, date_of_birth,
                      mobile, issue_district, citizenship_no)
VALUES ('Test', 'DDL', '2000-01-01',
        '9800000003', 'Kathmandu', 'DEMO-0003');
CREATE TABLE tcl_note (id INT);
ROLLBACK;
SELECT COUNT(*) AS still_there
FROM   customer WHERE mobile = '9800000003';               -- 1 (!)

-- clean-up for slide 28
DELETE FROM customer WHERE mobile IN ('9800000002', '9800000003');
DROP TABLE tcl_note;

-- ---------------------------------------------------------------- slide 29 · for each branch
SELECT b.name                      AS branch,
       COUNT(t.txn_id)             AS deposits_2026,
       COALESCE(SUM(t.amount), 0)  AS total_2026
FROM   branch b
LEFT   JOIN account a ON a.branch_id = b.branch_id
LEFT   JOIN txn t     ON t.account_id = a.account_id
                     AND t.txn_type = 'DEPOSIT'
                     AND t.txn_at >= '2026-01-01'
                     AND t.txn_at <  '2027-01-01'
GROUP  BY b.branch_id, b.name
ORDER  BY total_2026 DESC;

-- ---------------------------------------------------------------- slide 30 · top-N and "never"
SELECT c.customer_id,
       CONCAT(c.first_name, ' ', c.last_name) AS customer,
       SUM(l.principal) AS total_borrowed
FROM   customer c
JOIN   loan l ON l.customer_id = c.customer_id
GROUP  BY c.customer_id
ORDER  BY total_borrowed DESC, c.customer_id
LIMIT  5;

SELECT COUNT(*) AS never_borrowed
FROM   customer c
LEFT   JOIN loan l ON l.customer_id = c.customer_id
WHERE  l.loan_id IS NULL;

SELECT c.customer_id, c.first_name, c.last_name
FROM   customer c
WHERE  NOT EXISTS (SELECT 1 FROM loan l
                   WHERE l.customer_id = c.customer_id)
ORDER  BY c.customer_id
LIMIT  5;

SELECT COUNT(*) AS not_in_trap
FROM   customer
WHERE  customer_id NOT IN (SELECT customer_id FROM card);   -- 0: card has NULL customer_ids

-- ---------------------------------------------------------------- slide 31 · per category
SELECT loan_type,
       COUNT(*)                 AS loans,
       ROUND(AVG(principal), 2) AS avg_principal
FROM   loan
GROUP  BY loan_type
ORDER  BY FIELD(loan_type, 'PERSONAL', 'EDUCATION',
                           'HOME', 'BUSINESS');
