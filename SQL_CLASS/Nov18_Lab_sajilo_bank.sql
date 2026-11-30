
-- ===============================================================================
--  SAJILOBANK : UPLOAD-READY SQL SCRIPT
--  Nov 18 class : Advanced Databases (UFCFU3-15-3) : Er. Rabin Raj Gautam
--
--  "SajiloBank" is a FICTIONAL bank. All names, numbers and phone numbers are made up.
--
--  HOW TO USE (SQLyog or DBeaver)
--  ------------------------------
--  1. Create an EMPTY database yourself (any name you like) and SELECT it:
--        CREATE DATABASE my_bank CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
--     SQLyog : right-click the database in the left panel, then choose it as the
--              active database before you run the script.
--     DBeaver: double-click the database (it turns bold = active), or choose it in the
--              toolbar drop-down. Then open this file and run it as a SCRIPT (Alt+X).
--  2. Load this file: open it in the editor and run ALL statements
--     (SQLyog: Tools / File menu -> Execute SQL Script, or open the file and execute all.
--      DBeaver: File -> Open File, then Execute SQL Script (Alt+X).)
--  3. This script never uses CREATE DATABASE / USE and never mentions a database
--     name, so it runs in WHATEVER database is active.
--
--  SAFE TO RE-RUN: it starts by dropping the SajiloBank tables (and the practice tables
--  scratch_*, tdemo, customer_archive) IF THEY EXIST, in the active database only.
--  Do NOT run it in a database that has your own tables with these names:
--     branch, account_type, customer, account, account_holder, txn, loan.
--
--  WHAT IS INSIDE
--  --------------
--   SECTION 2   type experiments (FLOAT vs DECIMAL ...)         practice, uses scratch_ tables
--   SECTION 3   create the 7 tables (PK, FK, UNIQUE, CHECK)     LAB 1
--   SECTION 4   inspect what you built
--   SECTION 5   insert the sample data                          LAB 2
--   SECTION 6   health check: every balance = its ledger
--   SECTION 7   INSERT mistakes (deliberate errors, commented out)
--   SECTION 8   INSERT variants, UPDATE, DELETE, ALTER, TRUNCATE, transactions   LAB 3
--   SECTION 9   queries: aggregates, JOIN types (Table X / Table Y), NATURAL JOIN   LAB 4
--   SECTION 10  views                                           LAB 5
--   SECTION 12  index and EXPLAIN
--   SECTION 15  daily commands
--  Sections 11 (users and roles), 13 (transfer procedure) and 14 (audit trigger) need an
--  admin account and the DELIMITER command: they are in the second file
--  Nov18_SajiloBank_extras_admin.sql (run THIS file first).
--  (Section numbers match Nov18_SajiloBank_Complete_Queries.txt. Section 1 = creating the
--  database = the step you did yourself.)
--
--  After the script finishes, all data is exactly as in the slides: 4 branches, 3 account
--  types, 10 customers, 10 accounts, 11 account holders, 32 transactions, 4 loans.
--  Lines that start with  "-- EXPECT ERROR nnnn:"  are deliberate failures. Remove the
--  leading "-- " and run just that one line to watch the database say no. Put "-- " back.
--  Needs MySQL 8.0.16 or newer (older versions silently IGNORE CHECK rules).
-- ===============================================================================

-- Some tools switch "safe update mode" on. The practice sections use DELETE on a scratch
-- table without a WHERE clause, so make sure it is off for this session.
SET SQL_SAFE_UPDATES = 0;

-- Clean start in the ACTIVE database (views first, then children before parents).
DROP TABLE IF EXISTS y_card, x_customer;
DROP VIEW  IF EXISTS v_active_accounts;
DROP VIEW  IF EXISTS v_monthly_cashflow;
DROP VIEW  IF EXISTS v_customer_masked;
DROP VIEW  IF EXISTS v_account_summary;
DROP TABLE IF EXISTS scratch_m, scratch_r, scratch_ph, scratch_t, scratch_c, tdemo, customer_archive;
DROP TABLE IF EXISTS account_status_log;
DROP TABLE IF EXISTS loan;
DROP TABLE IF EXISTS txn;
DROP TABLE IF EXISTS account_holder;
DROP TABLE IF EXISTS account;
DROP TABLE IF EXISTS customer;
DROP TABLE IF EXISTS account_type;
DROP TABLE IF EXISTS branch;

-- Which database am I in?  (it must NOT say NULL)
SELECT DATABASE() AS active_database, VERSION() AS mysql_version;

-- =============================================================================
-- SECTION 2 : DATA TYPE EXPERIMENTS (practice tables scratch_*)  [DDL + DML]
-- =============================================================================

-- 2.1  Why money is NEVER FLOAT ----------------------------------------------------
-- FLOAT stores numbers in binary. 0.1 has no exact binary form, so tiny errors hide
-- in the 8th digit and ADD UP. DECIMAL stores decimal digits exactly.
CREATE TABLE scratch_m (f FLOAT, d DECIMAL(15,2));
INSERT INTO scratch_m VALUES (0.1,0.10),(0.1,0.10),(0.1,0.10),(0.1,0.10),(0.1,0.10),
                             (0.1,0.10),(0.1,0.10),(0.1,0.10),(0.1,0.10),(0.1,0.10);
-- Expected: float_total 1.0000000149011612, decimal_total 1.00, float_equals_one 0, decimal_equals_one 1
SELECT SUM(f) AS float_total, SUM(d) AS decimal_total,
       SUM(f) = 1 AS float_equals_one, SUM(d) = 1 AS decimal_equals_one
FROM scratch_m;
-- A plain literal in MySQL is DECIMAL (prints 0.3). A DOUBLE literal (1e0 style) shows the classic error:
SELECT 0.1+0.2 AS decimal_literal, 0.1e0+0.2e0 AS double_literal, (0.1e0+0.2e0)=0.3e0 AS equal;

-- 2.2  Integer ranges ---------------------------------------------------------------
-- TINYINT -128..127 (UNSIGNED 0..255), SMALLINT +-32,767, INT +-2.147 billion,
-- BIGINT +-9.2 quintillion. UNSIGNED doubles the top value (no negatives).
CREATE TABLE scratch_r (a TINYINT, b TINYINT UNSIGNED);
INSERT INTO scratch_r VALUES (127, 255);                -- the largest allowed values
-- EXPECT ERROR 1264:  INSERT INTO scratch_r (a) VALUES (200);

-- 2.3  A phone number is NOT a number ----------------------------------------------
CREATE TABLE scratch_ph (mobile_int INT, mobile_txt VARCHAR(15));
-- EXPECT ERROR 1264:  INSERT INTO scratch_ph (mobile_int) VALUES (9841000001);
INSERT INTO scratch_ph (mobile_txt) VALUES ('9841000001'), ('+977-9841000001'), ('0123');
SELECT * FROM scratch_ph;      -- text keeps the + sign and the leading zero. An INT would lose them.

-- 2.4  TIMESTAMP vs DATETIME (time zones) --------------------------------------------
-- TIMESTAMP is stored in UTC and shown in the session time zone. DATETIME is stored
-- exactly as written. TIMESTAMP also stops at the year 2038.
CREATE TABLE scratch_t (ts TIMESTAMP NULL, dt DATETIME);
SET @@session.time_zone = '+00:00';
INSERT INTO scratch_t VALUES ('2026-11-18 10:00:00', '2026-11-18 10:00:00');
SELECT 'UTC' AS session_zone, ts, dt FROM scratch_t;
SET @@session.time_zone = '+05:45';                          -- Nepal time
SELECT 'Nepal +05:45' AS session_zone, ts, dt FROM scratch_t;   -- ts shows 15:45, dt does not move
SET @@session.time_zone = SYSTEM;                            -- put the setting back
-- EXPECT ERROR 1292:  INSERT INTO scratch_t (ts) VALUES ('2040-01-01 00:00:00');   -- beyond 2038
-- EXPECT ERROR 1292:  INSERT INTO scratch_t (dt) VALUES ('2000-02-31 00:00:00');   -- no such day

-- 2.5  CHAR vs VARCHAR, DECIMAL overflow -----------------------------------------------
CREATE TABLE scratch_c (code CHAR(3), name VARCHAR(5), price DECIMAL(5,2));
INSERT INTO scratch_c VALUES ('NPL', 'Aarav', 999.99);       -- exactly fits
-- EXPECT ERROR 1406:  INSERT INTO scratch_c (code) VALUES ('ABCD');       -- Data too long
-- EXPECT ERROR 1264:  INSERT INTO scratch_c (price) VALUES (1000.00);     -- 5 digits in total, 2 after the point

-- 2.6  Throw the scratch tables away -------------------------------------------------
DROP TABLE scratch_m, scratch_r, scratch_ph, scratch_t, scratch_c;

-- =============================================================================
-- SECTION 3 : CREATE THE 7 TABLES  [DDL]  LAB 1
-- =============================================================================
-- ============================================================================
-- ORDER MATTERS: a FOREIGN KEY can only point at a table that ALREADY exists,
-- so we build PARENTS first, children after:

--      1 branch   2 account_type   3 customer      (no parents)
--      4 account                                   (needs branch, account_type)
--      5 account_holder                            (needs account, customer)
--      6 txn                                       (needs account)
--      7 loan                                      (needs customer)

-- KEY WORDS USED BELOW
-- --------------------
-- NOT NULL        the column must have a value
-- DEFAULT x       value used when you do not supply one
-- AUTO_INCREMENT  MySQL numbers the rows 1, 2, 3 ... for you
-- PRIMARY KEY     identifies exactly one row, unique + never NULL
-- UNIQUE KEY      no two rows may repeat this value (NULLs are allowed, several)
-- CHECK (...)     a business rule the data must obey
-- FOREIGN KEY     "this value must exist in the parent table"
-- ON DELETE RESTRICT   refuse to delete a parent that still has children
-- ON UPDATE CASCADE    if the parent key changes, children follow automatically
-- ENGINE = InnoDB      the storage engine with transactions and foreign keys
-- 3.1 branch : a lookup table. Surrogate primary key (a meaningless number).
CREATE TABLE branch (
  branch_id    SMALLINT UNSIGNED NOT NULL AUTO_INCREMENT,  -- SMALLINT: a bank has hundreds of branches, not millions
  branch_code  CHAR(4)           NOT NULL,                 -- fixed length, e.g. KTM1
  name         VARCHAR(60)       NOT NULL,
  district     VARCHAR(40)       NOT NULL,
  opened_on    DATE              NOT NULL,
  PRIMARY KEY (branch_id),
  UNIQUE KEY uq_branch_code (branch_code)                  -- two branches cannot share a code
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.2 account_type : lookup table with a NATURAL primary key
--     (SAV / CUR / FXD already mean something to people, so we use them as the key).
CREATE TABLE account_type (
  type_code      CHAR(3)       NOT NULL,
  type_name      VARCHAR(30)   NOT NULL,
  min_balance    DECIMAL(12,2) NOT NULL DEFAULT 0.00,      -- money = DECIMAL, never FLOAT
  interest_rate  DECIMAL(5,2)  NOT NULL DEFAULT 0.00,      -- percent per year, e.g. 8.50
  PRIMARY KEY (type_code),
  CONSTRAINT chk_type_rate CHECK (interest_rate BETWEEN 0 AND 25)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.3 customer : the table with the most rules.
CREATE TABLE customer (
  customer_id     INT UNSIGNED NOT NULL AUTO_INCREMENT,
  first_name      VARCHAR(40)  NOT NULL,
  last_name       VARCHAR(40)  NOT NULL,
  date_of_birth   DATE         NOT NULL,                   -- store the birth date, CALCULATE age (never store age)
  gender          ENUM('M','F','O') NULL,                  -- NULL = unknown / not given
  mobile          VARCHAR(15)  NOT NULL,                   -- TEXT, not INT (keeps + and leading zeros)
  email           VARCHAR(100) NULL,                       -- optional
  issue_district  VARCHAR(40)  NOT NULL,                   -- where the citizenship certificate was issued
  citizenship_no  VARCHAR(30)  NOT NULL,
  kyc_status      ENUM('PENDING','VERIFIED','REJECTED') NOT NULL DEFAULT 'PENDING',
  created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,                              -- filled by the server
  updated_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP, -- changes itself on every UPDATE
  PRIMARY KEY (customer_id),
  UNIQUE KEY uq_customer_mobile  (mobile),                 -- one mobile = one customer
  UNIQUE KEY uq_customer_email   (email),                  -- several NULL emails are fine
  UNIQUE KEY uq_customer_citizen (issue_district, citizenship_no),
      -- COMPOSITE UNIQUE: citizenship numbers repeat across districts, but the
      -- pair (district, number) must be unique. Same idea as Day 2a.
  CONSTRAINT chk_customer_dob CHECK (date_of_birth >= '1900-01-01')
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.4 account : money lives here. Two foreign keys (branch, account_type).
CREATE TABLE account (
  account_id   BIGINT UNSIGNED   NOT NULL AUTO_INCREMENT,   -- BIGINT: billions of rows over the years
  account_no   CHAR(12)          NOT NULL,                  -- the number printed on the passbook
  branch_id    SMALLINT UNSIGNED NOT NULL,                  -- MUST be the same type as branch.branch_id
  type_code    CHAR(3)           NOT NULL,                  -- MUST be the same type as account_type.type_code
  balance      DECIMAL(15,2)     NOT NULL DEFAULT 0.00,
  status       ENUM('ACTIVE','DORMANT','FROZEN','CLOSED') NOT NULL DEFAULT 'ACTIVE',
  opened_on    DATE              NOT NULL,
  created_at   TIMESTAMP         NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (account_id),
  UNIQUE KEY uq_account_no (account_no),
  CONSTRAINT chk_account_balance CHECK (balance >= 0),     -- no overdraft in this bank
  CONSTRAINT fk_account_branch FOREIGN KEY (branch_id)
    REFERENCES branch (branch_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_account_type FOREIGN KEY (type_code)
    REFERENCES account_type (type_code)
    ON UPDATE CASCADE ON DELETE RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.5 account_holder : JUNCTION table for the many-to-many link
--     (a joint account has 2 holders; a customer can hold many accounts).
--     No id column: the PAIR (account_id, customer_id) is the primary key.
CREATE TABLE account_holder (
  account_id   BIGINT UNSIGNED NOT NULL,
  customer_id  INT UNSIGNED    NOT NULL,
  holder_role  ENUM('PRIMARY','JOINT') NOT NULL DEFAULT 'PRIMARY',
  PRIMARY KEY (account_id, customer_id),                    -- COMPOSITE primary key
  CONSTRAINT fk_holder_account  FOREIGN KEY (account_id)
    REFERENCES account (account_id)   ON DELETE RESTRICT,
  CONSTRAINT fk_holder_customer FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id) ON DELETE RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.6 txn : the LEDGER. "transaction" is a reserved word, so we call it txn.
--     Append-only history: rows are added, never edited or deleted.
CREATE TABLE txn (
  txn_id         BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  account_id     BIGINT UNSIGNED NOT NULL,
  txn_type       ENUM('DEPOSIT','WITHDRAWAL','TRANSFER_IN','TRANSFER_OUT','FEE','INTEREST') NOT NULL,
  amount         DECIMAL(15,2)   NOT NULL,                  -- always POSITIVE, the sign comes from txn_type
  balance_after  DECIMAL(15,2)   NOT NULL,                  -- running balance of that account after this row
  channel        ENUM('BRANCH','ATM','MOBILE','QR') NOT NULL,
  reference_no   VARCHAR(20)     NULL,
  narration      VARCHAR(140)    NULL,
  txn_at         DATETIME        NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (txn_id),
  KEY idx_txn_account_date (account_id, txn_at),             -- an INDEX (speed only, not a rule)
  CONSTRAINT chk_txn_amount CHECK (amount > 0),
  CONSTRAINT fk_txn_account FOREIGN KEY (account_id)
    REFERENCES account (account_id) ON DELETE RESTRICT       -- never let deleting an account erase its history
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;

-- 3.7 loan
CREATE TABLE loan (
  loan_id        INT UNSIGNED      NOT NULL AUTO_INCREMENT,
  customer_id    INT UNSIGNED      NOT NULL,
  loan_type      ENUM('HOME','EDUCATION','BUSINESS','PERSONAL') NOT NULL,
  principal      DECIMAL(15,2)     NOT NULL,
  annual_rate    DECIMAL(5,2)      NOT NULL,
  tenure_months  SMALLINT UNSIGNED NOT NULL,
  disbursed_on   DATE              NOT NULL,
  status         ENUM('ACTIVE','CLOSED','DEFAULTED') NOT NULL DEFAULT 'ACTIVE',
  PRIMARY KEY (loan_id),
  CONSTRAINT chk_loan_principal CHECK (principal > 0),
  CONSTRAINT chk_loan_tenure    CHECK (tenure_months BETWEEN 1 AND 360),
  CONSTRAINT fk_loan_customer FOREIGN KEY (customer_id)
    REFERENCES customer (customer_id) ON DELETE RESTRICT
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COLLATE = utf8mb4_unicode_ci;
-- =============================================================================
-- SECTION 4 : INSPECT WHAT YOU BUILT  [DDL check]
-- =============================================================================
SHOW TABLES;                    -- expect 7 tables
DESCRIBE account;               -- columns, types, Key column: PRI / UNI / MUL
SHOW CREATE TABLE account;      -- the exact CREATE statement MySQL kept
SHOW INDEX FROM txn;            -- every index on the ledger table

-- Every foreign key in the database (expect 6 rows = the 6 arrows of the ER diagram):
SELECT constraint_name, table_name, referenced_table_name
FROM   information_schema.referential_constraints
WHERE  constraint_schema = DATABASE()
ORDER  BY table_name;
-- =============================================================================
-- SECTION 5 : INSERT THE SAMPLE DATA  [DML]  LAB 2  (parents before children)
-- =============================================================================
-- 5.1 branch (branch_id is NOT listed: AUTO_INCREMENT fills 1, 2, 3, 4)
INSERT INTO branch (branch_code, name, district, opened_on) VALUES
  ('KTM1', 'Kathmandu Main',   'Kathmandu', '2015-04-14'),
  ('PKR1', 'Pokhara Lakeside', 'Kaski',     '2017-09-01'),
  ('BRT1', 'Biratnagar Hub',   'Morang',    '2019-01-20'),
  ('BTL1', 'Butwal Center',    'Rupandehi', '2021-06-10');
-- A multi-row INSERT is ONE statement: if any row breaks a rule, NO row is saved.

-- 5.2 account_type
INSERT INTO account_type (type_code, type_name, min_balance, interest_rate) VALUES
  ('SAV', 'Savings',       1000.00, 4.00),
  ('CUR', 'Current',       5000.00, 0.00),
  ('FXD', 'Fixed Deposit', 50000.00, 8.50);

-- 5.3 customer
-- Notice: Aarav and Bina both have citizenship 4521 (different districts: allowed by the
--         composite UNIQUE). Chandra and Ishwor have NULL email (allowed, optional).
--         customer_id, created_at, updated_at are filled by the server.
INSERT INTO customer
  (first_name, last_name, date_of_birth, gender, mobile, email, issue_district, citizenship_no, kyc_status)
VALUES
  ('Aarav',  'Shrestha', '2001-04-12', 'M', '9841000001', 'aarav.shrestha@example.com', 'Kathmandu', '4521', 'VERIFIED'),
  ('Bina',   'Rai',      '1988-11-30', 'F', '9852000002', 'bina.rai@example.com',        'Morang',    '4521', 'VERIFIED'),
  ('Chandra','Gurung',   '1975-02-02', 'M', '9806000003', NULL,                          'Kaski',     '0377', 'VERIFIED'),
  ('Deepak', 'Thapa',    '1993-07-19', 'M', '9812000004', 'deepak.thapa@example.com',    'Rupandehi', '1180', 'VERIFIED'),
  ('Esha',   'Karki',    '2003-01-25', 'F', '9863000005', 'esha.karki@example.com',      'Lalitpur',  '2209', 'PENDING'),
  ('Fatima', 'Ansari',   '1990-09-09', 'F', '9801000006', 'fatima.ansari@example.com',   'Banke',     '0915', 'VERIFIED'),
  ('Gopal',  'Maharjan', '1982-12-15', 'M', '9818000007', 'gopal.maharjan@example.com',  'Bhaktapur', '3340', 'VERIFIED'),
  ('Hema',   'Tamang',   '1996-05-05', 'F', '9849000008', 'hema.tamang@example.com',     'Nuwakot',   '0642', 'VERIFIED'),
  ('Ishwor', 'Basnet',   '1979-03-21', 'M', '9851000009', NULL,                          'Jhapa',     '5518', 'REJECTED'),
  ('Jyoti',  'Pandey',   '1999-08-30', 'F', '9840000010', 'jyoti.pandey@example.com',    'Kaski',     '0721', 'VERIFIED');

-- 5.4 account (needs branch + account_type to exist: they do)
--     balance is the final balance after all the transactions in 5.6.
INSERT INTO account (account_id, account_no, branch_id, type_code, balance, status, opened_on) VALUES
  (1, '100100000001', 1, 'SAV', 87450.00, 'ACTIVE', '2024-03-15'),
  (2, '100100000002', 1, 'CUR', 254500.00, 'ACTIVE', '2024-06-01'),
  (3, '200100000003', 2, 'SAV', 67000.00, 'ACTIVE', '2023-11-20'),
  (4, '300100000004', 3, 'SAV', 33480.00, 'ACTIVE', '2025-01-10'),
  (5, '400100000005', 4, 'SAV', 31000.00, 'ACTIVE', '2025-08-05'),
  (6, '200100000006', 2, 'FXD', 500000.00, 'ACTIVE', '2025-02-01'),
  (7, '100100000007', 1, 'SAV', 40500.00, 'ACTIVE', '2025-05-18'),
  (8, '300100000008', 3, 'CUR', 325000.00, 'ACTIVE', '2024-09-09'),
  (9, '400100000009', 4, 'SAV', 18000.00, 'FROZEN', '2025-09-12'),
  (10, '100100000010', 1, 'SAV', 9000.00, 'DORMANT', '2022-04-04');;

-- 5.5 account_holder (needs account + customer). Account 3 is JOINT: Chandra + Jyoti.
INSERT INTO account_holder (account_id, customer_id, holder_role) VALUES
  (1, 1, 'PRIMARY'), (2, 2, 'PRIMARY'), (3, 3, 'PRIMARY'), (3, 10, 'JOINT'),
  (4, 2, 'PRIMARY'), (5, 4, 'PRIMARY'), (6, 3, 'PRIMARY'), (7, 6, 'PRIMARY'),
  (8, 7, 'PRIMARY'), (9, 8, 'PRIMARY'), (10, 10, 'PRIMARY');

-- 5.6 txn : the ledger. balance_after = running balance of THAT account after the row.
INSERT INTO txn (account_id, txn_type, amount, balance_after, channel, reference_no, narration, txn_at) VALUES
  (10, 'DEPOSIT', 9000.00, 9000.00, 'BRANCH', NULL, 'Small savings', '2026-01-15 10:00:00'),
  (6, 'DEPOSIT', 500000.00, 500000.00, 'BRANCH', NULL, 'Fixed deposit principal', '2026-09-01 09:30:00'),
  (1, 'DEPOSIT', 50000.00, 50000.00, 'BRANCH', NULL, 'Opening top-up', '2026-09-01 10:05:00'),
  (2, 'DEPOSIT', 200000.00, 200000.00, 'BRANCH', NULL, 'Shop sales deposit', '2026-09-02 12:00:00'),
  (3, 'DEPOSIT', 80000.00, 80000.00, 'BRANCH', NULL, 'Pension credit', '2026-09-03 10:30:00'),
  (1, 'WITHDRAWAL', 5000.00, 45000.00, 'ATM', NULL, 'ATM withdrawal Putalisadak', '2026-09-05 09:12:00'),
  (7, 'DEPOSIT', 60000.00, 60000.00, 'BRANCH', NULL, 'Business income', '2026-09-06 14:00:00'),
  (4, 'DEPOSIT', 45000.00, 45000.00, 'BRANCH', NULL, 'Cash deposit', '2026-09-08 09:00:00'),
  (8, 'DEPOSIT', 350000.00, 350000.00, 'BRANCH', NULL, 'Trading receipts', '2026-09-10 11:11:00'),
  (1, 'WITHDRAWAL', 1850.00, 43150.00, 'QR', NULL, 'Bhat-Bhateni QR payment', '2026-09-12 19:40:00'),
  (9, 'DEPOSIT', 18000.00, 18000.00, 'BRANCH', NULL, 'Opening deposit', '2026-09-14 10:00:00'),
  (5, 'DEPOSIT', 25000.00, 25000.00, 'BRANCH', NULL, 'Account funding', '2026-09-15 13:00:00'),
  (2, 'WITHDRAWAL', 75000.00, 125000.00, 'BRANCH', 'CHQ-0087', 'Cheque to supplier', '2026-09-20 15:45:00'),
  (3, 'WITHDRAWAL', 20000.00, 60000.00, 'ATM', NULL, 'Cash for puja', '2026-09-25 17:05:00'),
  (1, 'DEPOSIT', 30000.00, 73150.00, 'MOBILE', 'SAL-0926', 'Salary September', '2026-09-28 11:00:00'),
  (7, 'WITHDRAWAL', 15000.00, 45000.00, 'ATM', NULL, 'ATM withdrawal', '2026-10-02 16:30:00'),
  (1, 'TRANSFER_OUT', 10000.00, 63150.00, 'MOBILE', 'TRF-1003-01', 'Rent to Bina', '2026-10-03 14:20:00'),
  (2, 'TRANSFER_IN', 10000.00, 135000.00, 'MOBILE', 'TRF-1003-01', 'Rent from Aarav', '2026-10-03 14:20:00'),
  (2, 'DEPOSIT', 120000.00, 255000.00, 'BRANCH', NULL, 'Dashain sales', '2026-10-10 13:10:00'),
  (4, 'WITHDRAWAL', 12000.00, 33000.00, 'MOBILE', 'TRF-1012-02', 'Sent to Deepak', '2026-10-12 18:30:00'),
  (5, 'DEPOSIT', 12000.00, 37000.00, 'MOBILE', 'TRF-1012-02', 'From Bina', '2026-10-12 18:30:00'),
  (1, 'WITHDRAWAL', 2500.00, 60650.00, 'ATM', NULL, 'ATM withdrawal', '2026-10-15 08:30:00'),
  (8, 'WITHDRAWAL', 90000.00, 260000.00, 'BRANCH', 'CHQ-0112', 'Cheque to wholesaler', '2026-10-18 12:30:00'),
  (3, 'DEPOSIT', 15000.00, 75000.00, 'MOBILE', NULL, 'Family transfer in', '2026-10-20 10:00:00'),
  (1, 'DEPOSIT', 30000.00, 90650.00, 'MOBILE', 'SAL-1026', 'Salary October', '2026-10-28 11:00:00'),
  (7, 'WITHDRAWAL', 4500.00, 40500.00, 'QR', NULL, 'Restaurant QR payment', '2026-10-29 09:45:00'),
  (5, 'WITHDRAWAL', 6000.00, 31000.00, 'ATM', NULL, 'ATM withdrawal Butwal', '2026-10-30 12:00:00'),
  (2, 'FEE', 500.00, 254500.00, 'BRANCH', NULL, 'Quarterly service fee', '2026-10-31 16:00:00'),
  (1, 'WITHDRAWAL', 3200.00, 87450.00, 'QR', NULL, 'Daraz delivery COD via QR', '2026-11-02 20:15:00'),
  (3, 'WITHDRAWAL', 8000.00, 67000.00, 'ATM', NULL, 'ATM withdrawal Lakeside', '2026-11-05 11:25:00'),
  (4, 'INTEREST', 480.00, 33480.00, 'BRANCH', NULL, 'Quarterly interest credit', '2026-11-10 10:10:00'),
  (8, 'DEPOSIT', 65000.00, 325000.00, 'BRANCH', NULL, 'Customer payment', '2026-11-12 15:20:00');;

-- 5.7 loan
INSERT INTO loan (customer_id, loan_type, principal, annual_rate, tenure_months, disbursed_on, status) VALUES
  (2, 'BUSINESS',  1500000.00, 11.50,  60, '2025-03-01', 'ACTIVE'),
  (4, 'HOME',      6000000.00,  9.75, 240, '2024-07-15', 'ACTIVE'),
  (8, 'EDUCATION',  800000.00,  8.50,  48, '2025-10-10', 'ACTIVE'),
  (1, 'PERSONAL',   200000.00, 13.00,  24, '2024-05-01', 'CLOSED');

-- Quick look at what is now in every table:
SELECT 'branch' AS tbl, COUNT(*) AS row_count FROM branch
UNION ALL SELECT 'account_type', COUNT(*) FROM account_type
UNION ALL SELECT 'customer', COUNT(*) FROM customer
UNION ALL SELECT 'account', COUNT(*) FROM account
UNION ALL SELECT 'account_holder', COUNT(*) FROM account_holder
UNION ALL SELECT 'txn', COUNT(*) FROM txn
UNION ALL SELECT 'loan', COUNT(*) FROM loan;
-- expected: 4, 3, 10, 10, 11, 32, 4
-- =============================================================================
-- SECTION 6 : HEALTH CHECK (reconciliation)  [DQL]
-- =============================================================================
SELECT a.account_id,
       a.balance,
       SUM(CASE WHEN t.txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST')
                THEN t.amount ELSE -t.amount END) AS ledger_total,
       IF(a.balance = SUM(CASE WHEN t.txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST')
                               THEN t.amount ELSE -t.amount END), 'OK', 'MISMATCH') AS check_result
FROM   account a
JOIN   txn t ON t.account_id = a.account_id
GROUP  BY a.account_id, a.balance
ORDER  BY a.account_id;
-- =============================================================================
-- SECTION 7 : INSERT MISTAKES: each one must FAIL  [DML]  (un-comment ONE line at a time)
-- =============================================================================
-- EXPECT ERROR 1136 (column count):   INSERT INTO branch VALUES (9, 'X');
-- EXPECT ERROR 1364 (no default):     INSERT INTO branch (branch_code, name) VALUES ('ZZ01','No district');
-- EXPECT ERROR 1292 (bad date):       INSERT INTO branch (branch_code, name, district, opened_on) VALUES ('ZZ01','Test','Kaski','18-11-2026');
-- EXPECT ERROR 1406 (too long):       INSERT INTO branch (branch_code, name, district, opened_on) VALUES ('ABCDE','Test','Kaski','2026-11-18');
-- EXPECT ERROR 1054 (unquoted text):  INSERT INTO branch (branch_code, name, district, opened_on) VALUES (ZZ04,'Tom','Kaski','2026-11-18');
-- EXPECT ERROR 1452 (orphan FK):      INSERT INTO account (account_no, branch_id, type_code, opened_on) VALUES ('777700000001', 1, 'XXX', '2026-11-18');
-- EXPECT ERROR 1452 (branch 99):      INSERT INTO account (account_no, branch_id, type_code, balance, opened_on) VALUES ('999900000001', 99, 'SAV', 0, '2026-11-18');
-- EXPECT ERROR 1062 (duplicate):      INSERT INTO account (account_no, branch_id, type_code, balance, opened_on) VALUES ('100100000001', 1, 'SAV', 0, '2026-11-18');
-- EXPECT ERROR 1062 (dup mobile):     INSERT INTO customer (first_name,last_name,date_of_birth,mobile,issue_district,citizenship_no) VALUES ('Dup','Mobile','2000-01-01','9841000001','Kaski','9');
-- EXPECT ERROR 1062 (dup pair):       INSERT INTO account_holder VALUES (1,1,'PRIMARY');
-- EXPECT ERROR 1048 (NULL):           INSERT INTO account (account_no, branch_id, type_code, balance, opened_on) VALUES (NULL, 1, 'SAV', 0, '2026-11-18');
-- EXPECT ERROR 1265 (not in ENUM):    INSERT INTO customer (first_name,last_name,date_of_birth,mobile,issue_district,citizenship_no,kyc_status) VALUES ('Test','X','2000-01-01','9800000099','Kaski','1','MAYBE');
-- EXPECT ERROR 3819 (CHECK):          INSERT INTO account (account_no, branch_id, type_code, balance, opened_on) VALUES ('100100000099', 1, 'SAV', -50, '2026-11-18');
-- EXPECT ERROR 3819 (CHECK):          INSERT INTO txn (account_id,txn_type,amount,balance_after,channel) VALUES (1,'DEPOSIT',-500,0,'ATM');
-- EXPECT ERROR 1064 (reserved word):  CREATE TABLE order (id INT);   -- ORDER is a SQL keyword; use  orders
-- =============================================================================
-- SECTION 8 : INSERT VARIANTS, UPDATE, DELETE, ALTER, TRUNCATE, TRANSACTIONS  [DML + TCL]  LAB 3
-- =============================================================================
-- 8.1 Open a new customer + account + holder, linking them with LAST_INSERT_ID().
--     LAST_INSERT_ID() = the AUTO_INCREMENT id of YOUR most recent insert.
INSERT INTO customer
  (first_name, last_name, date_of_birth, mobile, issue_district, citizenship_no)
VALUES ('Kiran', 'Lama', '2000-10-10', '9800000011', 'Sindhupalchok', '8890');
SET @cid = LAST_INSERT_ID();                       -- remember the new customer_id

INSERT INTO account (account_no, branch_id, type_code, opened_on)
VALUES ('100100000011', 1, 'SAV', '2026-11-18');   -- balance and status come from DEFAULT
SET @aid = LAST_INSERT_ID();                       -- remember the new account_id

INSERT INTO account_holder (account_id, customer_id) VALUES (@aid, @cid);

SELECT c.customer_id, c.first_name, a.account_id, a.account_no, a.balance, a.status, ah.holder_role
FROM customer c
JOIN account_holder ah ON ah.customer_id = c.customer_id
JOIN account a         ON a.account_id   = ah.account_id
WHERE c.mobile = '9800000011';
-- In real life these three statements run inside ONE transaction.

-- 8.2 "Upsert": insert, or update if the key already exists.
--     Kiran's mobile already exists, so this UPDATES the email instead of failing.
INSERT INTO customer
  (first_name, last_name, date_of_birth, mobile, issue_district, citizenship_no)
VALUES ('Kiran', 'Lama', '2000-10-10', '9800000011', 'Sindhupalchok', '8890')
ON DUPLICATE KEY UPDATE email = 'kiran.lama@example.com';
SELECT customer_id, first_name, mobile, email FROM customer WHERE mobile = '9800000011';
-- (INSERT IGNORE and REPLACE INTO exist too, but avoid them on money tables:
--  IGNORE hides errors silently, REPLACE deletes the old row first.)

-- 8.3 INSERT ... SELECT : copy rows from one table into another.
CREATE TABLE customer_archive LIKE customer;       -- same columns and indexes, no rows
INSERT INTO customer_archive SELECT * FROM customer WHERE kyc_status = 'REJECTED';
SELECT customer_id, first_name, kyc_status FROM customer_archive;
DROP TABLE customer_archive;

-- 8.4 UPDATE : change existing rows.   GOLDEN RULE: SELECT first, then UPDATE.
SELECT customer_id, first_name, kyc_status FROM customer WHERE customer_id = 5;  -- look first: Esha is PENDING
DO SLEEP(1);                                                                     -- wait 1 second so updated_at can differ from created_at
UPDATE customer SET kyc_status = 'VERIFIED' WHERE customer_id = 5;               -- exactly one row
-- updated_at changed by itself (ON UPDATE CURRENT_TIMESTAMP): touched = 1
SELECT customer_id, first_name, kyc_status, updated_at <> created_at AS touched FROM customer WHERE customer_id = 5;
UPDATE customer SET kyc_status = 'PENDING' WHERE customer_id = 5;                -- put Esha back, so later queries match the slides
-- DANGER: UPDATE without WHERE changes EVERY row. Safe-update mode blocks it.
-- To see error 1175, run these two lines one at a time (then the third one to switch safe mode off again):
--   SET SQL_SAFE_UPDATES = 1;
-- EXPECT ERROR 1175:  UPDATE customer SET kyc_status = 'PENDING';
--   SET SQL_SAFE_UPDATES = 0;
-- A bank blocks an account with a STATUS change, never with a DELETE:
UPDATE account SET status = 'FROZEN' WHERE account_id = 7;     -- freeze it ...
UPDATE account SET status = 'ACTIVE' WHERE account_id = 7;     -- ... and put it back (so the sample data stays the same)

-- 8.5 DELETE : remove rows.  The FOREIGN KEY protects customers that have accounts.
-- EXPECT ERROR 1451:  DELETE FROM customer WHERE customer_id = 1;      -- Aarav has an account
-- Ishwor (id 9) has no account, so deleting him works. We do it INSIDE a transaction,
-- look at the count, then ROLLBACK to bring him back (DELETE can be undone, TRUNCATE cannot).
START TRANSACTION;
DELETE FROM customer WHERE customer_id = 9;
SELECT COUNT(*) AS customers_inside_transaction FROM customer;   -- 10 (the 11 customers, including Kiran, minus Ishwor)
ROLLBACK;
SELECT COUNT(*) AS customers_after_rollback FROM customer;       -- 11 again: Ishwor is back
-- EXPECT ERROR 1451:  DELETE FROM branch WHERE branch_id = 1;          -- branch still hosts accounts
-- EXPECT ERROR 3730:  DROP TABLE branch;                               -- referenced by a foreign key
-- EXPECT ERROR 1701:  TRUNCATE TABLE branch;                           -- also blocked

-- 8.6 ALTER TABLE : change a table that already holds data.
ALTER TABLE account ADD COLUMN closed_on DATE NULL AFTER opened_on;     -- new column
SHOW COLUMNS FROM account LIKE 'closed_on';
ALTER TABLE account DROP COLUMN closed_on;                              -- remove it again
ALTER TABLE customer ADD INDEX idx_customer_name (last_name, first_name);
SHOW INDEX FROM customer;
ALTER TABLE customer DROP INDEX idx_customer_name;

-- 8.7 DROP vs TRUNCATE vs DELETE on a scratch table: watch AUTO_INCREMENT.
CREATE TABLE tdemo (id INT AUTO_INCREMENT PRIMARY KEY, note VARCHAR(20));
INSERT INTO tdemo (note) VALUES ('a'), ('b'), ('c');
DELETE FROM tdemo;                                  -- DML: removes rows, counter KEEPS going
INSERT INTO tdemo (note) VALUES ('after DELETE');
SELECT * FROM tdemo;                                -- id = 4
TRUNCATE TABLE tdemo;                               -- DDL: empties the table, counter RESETS, no rollback
INSERT INTO tdemo (note) VALUES ('after TRUNCATE');
SELECT * FROM tdemo;                                -- id = 1
DROP TABLE tdemo;                                   -- DDL: table and structure are gone

-- 8.8 TRANSACTIONS (TCL). A transfer must be ALL OR NOTHING.
START TRANSACTION;                                  -- begin
UPDATE account SET balance = balance - 5000 WHERE account_id = 1;   -- Aarav
UPDATE account SET balance = balance + 5000 WHERE account_id = 2;   -- Bina
SELECT 'inside transaction' AS stage, account_id, balance FROM account WHERE account_id IN (1, 2);
ROLLBACK;                                           -- undo BOTH updates (use COMMIT to keep them)
SELECT 'after ROLLBACK' AS stage, account_id, balance FROM account WHERE account_id IN (1, 2);
-- A transaction that is stopped by a rule: the second UPDATE would make Aarav negative.
-- EXPECT ERROR 3819 on the 3rd line (then you must ROLLBACK yourself):
--   START TRANSACTION;
--   UPDATE account SET balance = balance + 999999 WHERE account_id = 2;
--   UPDATE account SET balance = balance - 999999 WHERE account_id = 1;
--   ROLLBACK;
-- (CREATE / ALTER / DROP / TRUNCATE end a transaction by themselves: they cannot be rolled back.)

-- Clean up the extra rows from 8.1 so the sample data is exactly as at the start:
DELETE FROM account_holder WHERE customer_id = (SELECT customer_id FROM (SELECT customer_id FROM customer WHERE mobile = '9800000011') x);
DELETE FROM account  WHERE account_no = '100100000011';
DELETE FROM customer WHERE mobile = '9800000011';
-- =============================================================================
-- SECTION 9 : QUERIES: AGGREGATES, JOIN TYPES, NATURAL JOIN  [DQL]  LAB 4
-- =============================================================================
-- 9.1 SELECT / WHERE / ORDER BY / LIMIT
-- Name the columns you need (avoid SELECT * in production). AS renames a column.
SELECT account_no, balance AS current_balance
FROM   account
WHERE  status = 'ACTIVE'
ORDER  BY balance DESC
LIMIT  3;                          -- LIMIT without ORDER BY gives arbitrary rows

-- WHERE operators: = <> < >  AND OR NOT  IN  BETWEEN  LIKE  IS NULL
SELECT txn_id, account_id, txn_type, amount, channel
FROM   txn
WHERE  txn_type = 'WITHDRAWAL'
  AND  channel IN ('ATM', 'QR')
  AND  amount BETWEEN 3000 AND 20000      -- BETWEEN includes both ends
ORDER  BY amount DESC;
-- AND is evaluated before OR: when mixing them, use brackets.

SELECT txn_id, narration FROM txn WHERE narration LIKE '%ATM%' ORDER BY txn_id LIMIT 3;  -- % = any text
SELECT DISTINCT channel FROM txn;                       -- remove duplicate rows

-- 9.2 NULL : "unknown". NULL = NULL is NOT true, so use IS NULL.
SELECT customer_id, first_name FROM customer WHERE email = NULL;     -- WRONG: always empty
SELECT customer_id, first_name FROM customer WHERE email IS NULL;    -- correct (Chandra, Ishwor)
SELECT COUNT(*)                       AS all_rows,         -- counts rows
       COUNT(email)                   AS with_email,       -- counts NON-NULL values only
       COUNT(DISTINCT issue_district) AS districts
FROM customer;

-- 9.3 Everyday functions
SELECT CONCAT_WS(' ', first_name, last_name)                AS full_name,
       CONCAT(LEFT(mobile,3), 'XXXX', RIGHT(mobile,3))      AS masked_mobile,   -- hide the middle
       DATE_FORMAT(date_of_birth, '%d %b %Y')               AS born,
       TIMESTAMPDIFF(YEAR, date_of_birth, '2026-11-18')     AS age,             -- correct way to get age
       COALESCE(email, '(no email)')                        AS email            -- first non-NULL value
FROM   customer
WHERE  customer_id <= 3;
SELECT ROUND(AVG(balance),2) AS average_balance, FORMAT(SUM(balance),0) AS total_deposits FROM account;
SELECT DATEDIFF('2026-11-18', opened_on) AS days_open, account_no FROM account ORDER BY days_open DESC LIMIT 3;

-- 9.3a AGGREGATE FUNCTIONS : many rows in, ONE answer out.
--      COUNT = how many, SUM = total, AVG = average, MIN = smallest, MAX = largest.
SELECT COUNT(*)               AS accounts,
       SUM(balance)           AS total,
       ROUND(AVG(balance), 2) AS average,
       MIN(balance)           AS smallest,
       MAX(balance)           AS largest
FROM   account;                                   -- 10 | 1365930.00 | 136593.00 | 9000.00 | 500000.00

-- COUNT three ways:  COUNT(*) = rows,  COUNT(column) = non-NULL values,  COUNT(DISTINCT column) = different values
SELECT COUNT(*)                       AS all_customers,
       COUNT(email)                   AS with_email,
       COUNT(DISTINCT issue_district) AS districts
FROM   customer;                                  -- 10 | 8 | 9

-- WHERE first, THEN aggregate: the aggregate only sees the rows that passed WHERE.
SELECT SUM(balance) AS active_total FROM account WHERE status = 'ACTIVE';              -- 1338930.00
SELECT ROUND(AVG(balance), 2) AS avg_savings FROM account WHERE type_code = 'SAV';    -- 40918.57
SELECT COUNT(*) AS atm_withdrawals, SUM(amount) AS atm_total
FROM   txn WHERE txn_type = 'WITHDRAWAL' AND channel = 'ATM';                          -- 6 | 56500.00
SELECT MAX(amount) AS biggest_withdrawal FROM txn WHERE txn_type = 'WITHDRAWAL';       -- 90000.00

-- No rows match? COUNT gives 0, but SUM / AVG / MIN / MAX give NULL. COALESCE turns NULL into 0.
SELECT COUNT(*) AS n, SUM(balance) AS total, COALESCE(SUM(balance), 0) AS total_or_zero
FROM   account WHERE status = 'CLOSED';           -- 0 | NULL | 0.00

-- MIN and MAX also work on dates and text.
SELECT MIN(opened_on) AS oldest_account, MAX(opened_on) AS newest_account FROM account;        -- 2022-04-04 | 2025-09-12
SELECT MIN(first_name) AS first_alphabetically, MAX(first_name) AS last_alphabetically FROM customer;   -- Aarav | Jyoti

-- 9.4 GROUP BY: many rows in, one row per group out.
-- Every column in SELECT must be in GROUP BY or inside COUNT/SUM/AVG/MIN/MAX.
SELECT type_code,
       COUNT(*)               AS accounts,
       SUM(balance)           AS total,
       ROUND(AVG(balance), 2) AS average,
       MIN(balance)           AS smallest,
       MAX(balance)           AS largest
FROM   account
GROUP  BY type_code;

-- WHERE filters ROWS (before grouping), HAVING filters GROUPS (after grouping).
SELECT   branch_id, COUNT(*) AS accounts, SUM(balance) AS deposits
FROM     account
WHERE    status = 'ACTIVE'
GROUP BY branch_id
HAVING   SUM(balance) > 300000
ORDER BY deposits DESC;

-- 9.4a GROUP BY in the bank: more use cases
-- Aggregate + JOIN: deposits per branch. JOIN ... USING (branch_id) first, then GROUP BY the branch.
-- (NATURAL JOIN would NOT work here: account and branch also share the name opened_on.)
SELECT name AS branch, COUNT(*) AS accounts, SUM(balance) AS deposits, ROUND(AVG(balance), 2) AS average
FROM   branch JOIN account USING (branch_id)
GROUP  BY branch_id, name
ORDER  BY deposits DESC;

-- Customers with MORE THAN ONE account. Step 1: a count for every customer.
SELECT customer_id, first_name, COUNT(*) AS accounts
FROM   customer NATURAL JOIN account_holder
GROUP  BY customer_id, first_name
ORDER  BY customer_id;                            -- 8 rows (Esha and Ishwor have no account)
-- Step 2: HAVING keeps only the GROUPS whose count is above 1  (WHERE cannot do this).
SELECT customer_id, first_name, COUNT(*) AS accounts
FROM   customer NATURAL JOIN account_holder
GROUP  BY customer_id, first_name
HAVING COUNT(*) > 1
ORDER  BY customer_id;                            -- Bina, Chandra, Jyoti (2 each)

-- The ledger: withdrawals by channel, and all transactions by type.
SELECT channel, COUNT(*) AS times, SUM(amount) AS total, MAX(amount) AS biggest
FROM   txn WHERE txn_type = 'WITHDRAWAL'
GROUP  BY channel ORDER BY total DESC;
SELECT txn_type, COUNT(*) AS n, SUM(amount) AS total FROM txn GROUP BY txn_type ORDER BY total DESC;

-- First and last transaction per account (the starting point of the dormant-account query in 9.8).
SELECT account_id, COUNT(*) AS txns, MIN(txn_at) AS first_txn, MAX(txn_at) AS last_txn
FROM   txn GROUP BY account_id ORDER BY account_id;

-- Accounts by status, and money lent by loan type (active loans only).
SELECT status, COUNT(*) AS accounts, SUM(balance) AS total FROM account GROUP BY status ORDER BY status;
SELECT loan_type, COUNT(*) AS loans, SUM(principal) AS lent, ROUND(AVG(annual_rate), 2) AS avg_rate
FROM   loan WHERE status = 'ACTIVE' GROUP BY loan_type ORDER BY lent DESC;

-- MySQL extras: GROUP_CONCAT lists the members of each group in one cell,
-- WITH ROLLUP adds a grand-total row (GROUPING() tells you which row it is).
SELECT type_code, GROUP_CONCAT(account_id ORDER BY account_id) AS accounts FROM account GROUP BY type_code;
SELECT IF(GROUPING(channel), 'ALL CHANNELS', channel) AS channel, COUNT(*) AS times, SUM(amount) AS total
FROM   txn WHERE txn_type = 'WITHDRAWAL'
GROUP  BY channel WITH ROLLUP;

-- Errors worth recognising:
-- EXPECT ERROR 1055: SELECT branch_id, account_no, COUNT(*) FROM account GROUP BY branch_id;       -- account_no not grouped
-- EXPECT ERROR 1052: SELECT account_id FROM account a JOIN txn t ON t.account_id = a.account_id;   -- ambiguous column
-- EXPECT ERROR 1054: SELECT nosuch_col FROM branch;
-- EXPECT ERROR 1146: SELECT * FROM nosuch_table;
-- EXPECT ERROR 1064: SELEC * FROM branch;

-- 9.5 JOIN : stitch tables back together with  foreign key = primary key.
--      (Start with NATURAL JOIN in 9.5a: it is the easiest. ON is explained in 9.5b.)
-- 9.5p JOIN PLAYGROUND : Table X and Table Y (tiny tables so you can SEE every join).
--      Table X = customers (4 rows).  Table Y = cards (4 rows).  The link: customer_id.
--        Aarav has TWO cards, Bina has one, Esha and Ishwor have none,
--        and card C104 is not issued yet (its customer_id is NULL).
--      No keys on purpose: this is a throw-away playground (dropped at the end of SECTION 9).
DROP TABLE IF EXISTS y_card;
DROP TABLE IF EXISTS x_customer;
CREATE TABLE x_customer (customer_id INT, name VARCHAR(20));
INSERT INTO x_customer VALUES (1,'Aarav'),(2,'Bina'),(3,'Esha'),(4,'Ishwor');
CREATE TABLE y_card (card_no CHAR(4), customer_id INT NULL, card_type VARCHAR(10));
INSERT INTO y_card VALUES ('C101',1,'Debit'),('C102',1,'Credit'),('C103',2,'Debit'),('C104',NULL,'Debit');
SELECT * FROM x_customer;
SELECT * FROM y_card;

-- INNER JOIN : only the rows that match in BOTH tables.                      -> 3 rows
SELECT x.customer_id AS x_id, x.name, y.card_no, y.customer_id AS y_id, y.card_type
FROM   x_customer x INNER JOIN y_card y ON x.customer_id = y.customer_id
ORDER  BY y.card_no;
-- LEFT JOIN : ALL rows of X, plus the matching rows of Y (NULL where there is no card).   -> 5 rows
SELECT x.customer_id AS x_id, x.name, y.card_no, y.customer_id AS y_id, y.card_type
FROM   x_customer x LEFT JOIN y_card y ON x.customer_id = y.customer_id
ORDER  BY x.customer_id, y.card_no;
-- RIGHT JOIN : ALL rows of Y, plus the matching rows of X (NULL name for the unissued card).   -> 4 rows
SELECT x.customer_id AS x_id, x.name, y.card_no, y.customer_id AS y_id, y.card_type
FROM   x_customer x RIGHT JOIN y_card y ON x.customer_id = y.customer_id
ORDER  BY y.card_no;
-- FULL OUTER JOIN : all rows from both sides. MySQL has NO FULL JOIN keyword:
-- EXPECT ERROR 1064:  SELECT x.name, y.card_no FROM x_customer x FULL OUTER JOIN y_card y ON x.customer_id = y.customer_id;
-- ... so build it as  LEFT JOIN  UNION  RIGHT JOIN  (UNION removes the duplicate matched rows).   -> 6 rows
SELECT x.customer_id AS x_id, x.name, y.card_no, y.customer_id AS y_id, y.card_type
FROM   x_customer x LEFT JOIN y_card y ON x.customer_id = y.customer_id
UNION
SELECT x.customer_id, x.name, y.card_no, y.customer_id, y.card_type
FROM   x_customer x RIGHT JOIN y_card y ON x.customer_id = y.customer_id
ORDER  BY x_id, card_no;
-- "Who has NO card?" and "which card has NO customer?"  (LEFT / RIGHT JOIN ... IS NULL)
SELECT x.name FROM x_customer x LEFT JOIN y_card y ON x.customer_id = y.customer_id WHERE y.card_no IS NULL;         -- Esha, Ishwor
SELECT y.card_no FROM x_customer x RIGHT JOIN y_card y ON x.customer_id = y.customer_id WHERE x.customer_id IS NULL;  -- C104
-- NATURAL JOIN : both tables have a column called customer_id, so MySQL joins on it by itself. -> 3 and 5 rows
SELECT * FROM x_customer NATURAL JOIN y_card ORDER BY customer_id, card_no;
SELECT * FROM x_customer NATURAL LEFT JOIN y_card ORDER BY customer_id, card_no;
-- CROSS JOIN : every row of one table with every row of the other (no matching).   -> 4 x 4 = 16 rows
SELECT COUNT(*) AS cross_rows FROM x_customer CROSS JOIN y_card;
-- A useful CROSS JOIN: every customer with every account type (2 customers x 3 types = 6 rows).
SELECT c.first_name, t.type_name
FROM   customer c CROSS JOIN account_type t
WHERE  c.customer_id <= 2
ORDER  BY c.customer_id, t.type_code;
-- Forget the join condition and you get a CROSS JOIN by accident: 10 customers x 10 accounts = 100 rows.
SELECT COUNT(*) AS cust_x_acct FROM customer CROSS JOIN account;
-- SELF JOIN : a table joined to ITSELF (two aliases). Pairs of customers whose citizenship was issued in the same district.
SELECT c1.first_name AS customer_1, c2.first_name AS customer_2, c1.issue_district AS district
FROM   customer c1 JOIN customer c2
       ON  c1.issue_district = c2.issue_district AND c1.customer_id < c2.customer_id;     -- Chandra + Jyoti (Kaski)
-- Without the  c1.customer_id < c2.customer_id  rule every customer is paired with ITSELF (and pairs appear twice): 12 rows.
SELECT COUNT(*) AS without_less_than
FROM   customer c1 JOIN customer c2 ON c1.issue_district = c2.issue_district;

-- 9.5a NATURAL JOIN : the easiest join.  NO "ON" clause.
--      MySQL looks at the COLUMN NAMES of both tables and joins on every column that has
--      the SAME NAME. The shared column appears only once in the result.
--      customer and account_holder share only the name  customer_id  -> safe.
SELECT first_name, account_id, holder_role
FROM   customer
NATURAL JOIN account_holder
ORDER  BY customer_id, account_id;                       -- 11 rows (Jyoti appears twice)

-- Chain one NATURAL JOIN per extra table. Each step shares exactly ONE column name:
--   account_holder + account      -> account_id
--   (result)       + account_type -> type_code
SELECT account_no, holder_role, type_name, balance
FROM   account_holder
NATURAL JOIN account
NATURAL JOIN account_type
ORDER  BY account_id, holder_role;                       -- 11 rows

-- NATURAL LEFT JOIN keeps EVERY row of the left table, no match -> NULL.
-- "NATURAL LEFT JOIN ... WHERE right_column IS NULL" = rows with NO match.
SELECT customer_id, first_name, kyc_status               -- customers with no account
FROM   customer
NATURAL LEFT JOIN account_holder
WHERE  account_id IS NULL;                               -- Esha and Ishwor

-- CAREFUL: NATURAL JOIN guesses. It joins on EVERY same-name column.
-- account and branch share TWO names: branch_id AND opened_on, so this returns 0 rows,
-- with no error and no warning:
SELECT account_no, name FROM account NATURAL JOIN branch;      -- Empty set
-- Check shared names before using NATURAL JOIN (DESCRIBE both tables) or ask the catalogue:
SELECT a.table_name AS t1, b.table_name AS t2, GROUP_CONCAT(a.column_name) AS shared_names
FROM   information_schema.columns a
JOIN   information_schema.columns b
       ON  a.table_schema = b.table_schema AND a.column_name = b.column_name AND a.table_name < b.table_name
WHERE  a.table_schema = DATABASE()
GROUP  BY a.table_name, b.table_name
ORDER  BY t1, t2;
-- Safe pairs: customer+account_holder, account_holder+account, account+account_type,
--             account+txn, customer+loan.   Risky: account+branch (opened_on),
--             account+customer (created_at), account+loan (status).
-- FIX = USING (one column you choose), or ON:
SELECT account_no, name AS branch FROM account JOIN branch USING (branch_id) ORDER BY account_no;

-- Same join, three spellings (all return the same 11 rows):
SELECT customer_id, first_name, account_id, holder_role FROM customer NATURAL JOIN account_holder;
SELECT customer_id, first_name, account_id, holder_role FROM customer JOIN account_holder USING (customer_id);
SELECT c.customer_id, c.first_name, h.account_id, h.holder_role
FROM   customer c JOIN account_holder h ON c.customer_id = h.customer_id;

-- 9.5b Longer joins use ON: it allows extra rules and any column names.
-- INNER JOIN: only rows that match on BOTH sides.
SELECT CONCAT(c.first_name, ' ', c.last_name) AS holder,
       a.account_no, ah.holder_role, a.status
FROM   customer c
JOIN   account_holder ah ON ah.customer_id = c.customer_id
JOIN   account a         ON a.account_id   = ah.account_id
ORDER  BY c.customer_id, a.account_id;
-- Account 200100000003 appears twice (Chandra PRIMARY, Jyoti JOINT): the junction table at work.

-- LEFT JOIN: keep ALL rows of the left table. "LEFT JOIN ... WHERE right.key IS NULL"
-- is the standard pattern for "rows that have NO match".
SELECT c.customer_id, c.first_name, c.kyc_status        -- customers with no account
FROM   customer c
LEFT   JOIN account_holder ah ON ah.customer_id = c.customer_id
WHERE  ah.account_id IS NULL;                           -- Esha (PENDING) and Ishwor (REJECTED)

SELECT b.name AS branch,                                -- every branch, even one with no accounts
       COUNT(a.account_id)        AS accounts,          -- COUNT(a.account_id), not COUNT(*)
       COALESCE(SUM(a.balance),0) AS deposits           -- NULL sum -> 0
FROM   branch b
LEFT   JOIN account a ON a.branch_id = b.branch_id
GROUP  BY b.branch_id, b.name
ORDER  BY deposits DESC;

-- Four tables, one readable answer (this becomes the view in SECTION 10):
SELECT a.account_no,
       CONCAT(c.first_name, ' ', c.last_name) AS primary_holder,
       t.type_name, b.name AS branch, a.balance, a.status
FROM   account a
JOIN   account_holder h ON h.account_id = a.account_id AND h.holder_role = 'PRIMARY'
JOIN   customer c       ON c.customer_id = h.customer_id
JOIN   account_type t   ON t.type_code   = a.type_code
JOIN   branch b         ON b.branch_id   = a.branch_id
ORDER  BY a.balance DESC;

-- 9.6 Subqueries : a query inside a query.
SELECT account_no, balance FROM account
WHERE  balance > (SELECT AVG(balance) FROM account);                            -- scalar: one value
SELECT account_no, balance FROM account
WHERE  account_id IN (SELECT account_id FROM txn WHERE amount >= 100000);       -- IN: a list
SELECT account_no, balance FROM account a
WHERE  EXISTS (SELECT 1 FROM txn t WHERE t.account_id = a.account_id AND t.channel = 'QR');  -- EXISTS: "has any"
-- NOT IN returns NOTHING if the subquery can return NULL, prefer NOT EXISTS or LEFT JOIN ... IS NULL.

-- 9.7 CASE (if-then-else) and WINDOW functions (MySQL 8+)
SELECT account_no, balance,
       CASE WHEN balance >= 300000 THEN 'HIGH'
            WHEN balance >=  50000 THEN 'MID'
            ELSE                        'LOW' END AS tier
FROM   account
ORDER  BY balance DESC;

-- Running balance: a window function keeps every row and adds a calculation across rows.
-- It must equal the stored balance_after column (a cross-check of the ledger).
SELECT txn_id, DATE(txn_at) AS day, txn_type, amount, balance_after,
       SUM(CASE WHEN txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN amount ELSE -amount END)
         OVER (ORDER BY txn_at, txn_id) AS running
FROM   txn
WHERE  account_id = 1;

-- Rank accounts inside each branch:
SELECT branch_id, account_id, balance,
       RANK() OVER (PARTITION BY branch_id ORDER BY balance DESC) AS rank_in_branch
FROM   account
ORDER  BY branch_id, rank_in_branch;

-- 9.8 Reports
-- Monthly cash flow: SUM(CASE ...) turns rows into columns (the standard reporting trick).
SELECT DATE_FORMAT(txn_at, '%Y-%m') AS month,
       SUM(CASE WHEN txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN amount ELSE 0 END) AS money_in,
       SUM(CASE WHEN txn_type IN ('WITHDRAWAL','TRANSFER_OUT','FEE')  THEN amount ELSE 0 END) AS money_out
FROM   txn
GROUP  BY DATE_FORMAT(txn_at, '%Y-%m')
ORDER  BY month;

-- Mini-statement: the last 5 transactions of one account.
SELECT txn_id, txn_at, txn_type, amount, balance_after
FROM   txn
WHERE  account_id = 1
ORDER  BY txn_at DESC
LIMIT  5;

-- Net movement in October 2026. A half-open date range ( >= start AND < next month )
-- never misses the last second of the month.
SELECT account_id,
       SUM(CASE WHEN txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN amount ELSE -amount END) AS net
FROM   txn
WHERE  txn_at >= '2026-10-01' AND txn_at < '2026-11-01'
GROUP  BY account_id
ORDER  BY net DESC;

-- Dormant accounts: no transaction in the last 60 days (as of 18 Nov 2026).
-- LEFT JOIN keeps accounts with ZERO transactions, HAVING filters the groups.
SELECT a.account_id, a.account_no, a.status, MAX(t.txn_at) AS last_txn
FROM   account a
LEFT   JOIN txn t ON t.account_id = a.account_id
GROUP  BY a.account_id, a.account_no, a.status
HAVING last_txn IS NULL
    OR last_txn < DATE_SUB('2026-11-18', INTERVAL 60 DAY)
ORDER  BY last_txn;
-- Account 6 (a fixed deposit) is quiet BY DESIGN: a real rule would exclude type FXD.


-- Clean up the JOIN playground.
DROP TABLE y_card;
DROP TABLE x_customer;
-- =============================================================================
-- SECTION 10 : VIEWS  [DQL]  LAB 5
-- =============================================================================
-- 10.1 Simplify: the 4-table join from 9.5, saved once.
CREATE VIEW v_account_summary AS
SELECT a.account_id, a.account_no,
       CONCAT(c.first_name, ' ', c.last_name) AS primary_holder,
       t.type_name, b.name AS branch, a.balance, a.status
FROM   account a
JOIN   account_holder h ON h.account_id = a.account_id AND h.holder_role = 'PRIMARY'
JOIN   customer c       ON c.customer_id = h.customer_id
JOIN   account_type t   ON t.type_code   = a.type_code
JOIN   branch b         ON b.branch_id   = a.branch_id;

SELECT account_no, primary_holder, branch, balance
FROM   v_account_summary
WHERE  balance > 100000
ORDER  BY balance DESC;

-- 10.2 Security: show columns, hide secrets (no email, no birth date, no citizenship no.).
CREATE VIEW v_customer_masked AS
SELECT customer_id,
       CONCAT(first_name, ' ', last_name)               AS full_name,
       CONCAT(LEFT(mobile,3), 'XXXX', RIGHT(mobile,3)) AS mobile_masked,
       kyc_status
FROM   customer;
SELECT * FROM v_customer_masked ORDER BY customer_id LIMIT 5;

-- 10.3 Reporting view for dashboards.
CREATE VIEW v_monthly_cashflow AS
SELECT DATE_FORMAT(txn_at,'%Y-%m') AS month,
       SUM(CASE WHEN txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN amount ELSE 0 END) AS money_in,
       SUM(CASE WHEN txn_type IN ('WITHDRAWAL','TRANSFER_OUT','FEE')  THEN amount ELSE 0 END) AS money_out
FROM   txn
GROUP  BY DATE_FORMAT(txn_at,'%Y-%m');
SELECT * FROM v_monthly_cashflow ORDER BY month DESC;

-- 10.4 An updatable view with a guard. WITH CHECK OPTION refuses changes that would
--      make the row disappear from the view.
CREATE VIEW v_active_accounts AS
SELECT account_id, account_no, balance, status
FROM   account
WHERE  status = 'ACTIVE'
WITH CHECK OPTION;
-- EXPECT ERROR 1369: UPDATE v_active_accounts SET status = 'FROZEN' WHERE account_id = 1;
-- EXPECT ERROR 1288: UPDATE v_monthly_cashflow SET money_in = 0;   -- aggregated views cannot be updated

-- 10.5 Managing views
SHOW FULL TABLES WHERE Table_type = 'VIEW';       -- list the views
SHOW CREATE VIEW v_customer_masked;               -- see a views SQL
-- CREATE OR REPLACE VIEW name AS ...             -- change a view
-- DROP VIEW IF EXISTS name,                      -- remove a view (the data is untouched)
-- =============================================================================
-- SECTION 12 : INDEXES AND EXPLAIN  (speed)
-- =============================================================================
EXPLAIN SELECT * FROM txn WHERE narration = 'Salary October';   -- no index: type = ALL (reads every row)
CREATE INDEX idx_txn_narration ON txn (narration);
EXPLAIN SELECT * FROM txn WHERE narration = 'Salary October';   -- now type = ref, key = idx_txn_narration
-- Our composite index (account_id, txn_at) serves "this account, this date range":
EXPLAIN SELECT * FROM txn WHERE account_id = 1 AND txn_at >= '2026-10-01';
DROP INDEX idx_txn_narration ON txn;                            -- keep only what you query
-- =============================================================================
-- SECTION 15 : DAILY COMMANDS
-- =============================================================================
SELECT VERSION(), DATABASE(), CURRENT_USER();            -- where am I, who am I?
-- ALWAYS check the right server BEFORE a risky command:   SELECT DATABASE(), @@hostname,
SHOW DATABASES;
SHOW TABLES;
DESCRIBE account;
SHOW CREATE TABLE account;
SHOW INDEX FROM txn;
SHOW FULL PROCESSLIST;                                   -- who is connected, what is running
-- KILL QUERY 1234,                                      -- stop a runaway query (use the Id from the processlist)
SHOW VARIABLES LIKE 'sql_mode';
SELECT table_name, table_rows,                           -- how big is each table?
       ROUND((data_length + index_length) / 1024) AS size_kb
FROM   information_schema.tables
WHERE  table_schema = DATABASE() AND table_type = 'BASE TABLE'
ORDER  BY (data_length + index_length) DESC;

-- BACKUP AND RESTORE (run these in the operating-system terminal, NOT in SQL):
--   mysqldump -u root -p --single-transaction --routines --triggers YOUR_DB > backup_2026-11-18.sql
--   mysql -u root -p -e "CREATE DATABASE my_bank_restored;"
--   mysql -u root -p my_bank_restored < backup_2026-11-18.sql
-- --single-transaction takes a consistent InnoDB snapshot without locking writers.
-- --routines --triggers include the procedure and trigger above.
-- If the restore complains about GTID_PURGED, add  --set-gtid-purged=OFF  to the dump command.
-- A backup you have never RESTORED is only a hope: restore to a test database and
-- run the health check from SECTION 6 on it.
-- Run these in SQL (as root), then compare row counts with the original:
--   SELECT COUNT(*) FROM my_bank_restored.txn;     -- expect 32 (34 if you also ran the transfer procedure from the extras file)
-- End of script. Next (optional, needs an admin account): Nov18_SajiloBank_extras_admin.sql
SELECT 'All sections ran. Your SajiloBank database is ready.' AS finished;
