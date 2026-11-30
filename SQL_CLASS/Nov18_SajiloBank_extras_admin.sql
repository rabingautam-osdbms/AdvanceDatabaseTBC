
-- ===============================================================================
--  SAJILOBANK : EXTRAS (users and roles, transfer procedure, audit trigger)
--  Nov 18 class : OPTIONAL second file : Er. Rabin Raj Gautam
--
--  RUN Nov18_Lab_sajilo_bank.sql FIRST (it creates the tables and data), in the same
--  database. Then, with that SAME database active, run this file.
--
--  Needs: an ADMIN account (for example root), because it creates users and roles,
--  a procedure and a trigger. It never mentions a database name: GRANT ... ON txn
--  means "the table txn in the ACTIVE database".
--
--  ABOUT "DELIMITER":  a stored procedure or trigger contains semicolons inside its body.
--  The line  DELIMITER //  tells the tool to end a statement at // instead. SQLyog and
--  the mysql command-line client understand it when you run the whole file as a script.
--  If your tool complains about DELIMITER (or shows a syntax error near it), then
--  select ONE block, from CREATE PROCEDURE (or CREATE TRIGGER) down to the line  END //
--  (do not select the DELIMITER lines) and execute only the selection.
--
--  WHAT CHANGES: after this file, the balances of accounts 1 and 2 are 85,450 and 256,500
--  and 2 more ledger rows exist (the Rs 2,000 transfer), and account_status_log has rows.
--  To get back to the slide numbers, run Nov18_Lab_sajilo_bank.sql again.
--
--  The lab users ram.teller and sita.auditor stay in place after this file, so you can log in
--  as them. Remove them at the end of the lab (SECTION 16 at the bottom).
--  The passwords below are LAB-ONLY. Real passwords never go in a file.
-- ===============================================================================

SET SQL_SAFE_UPDATES = 0;
SELECT DATABASE() AS active_database;
SELECT COUNT(*) AS accounts_loaded FROM account;       -- must say 10: if it fails, run the main file first

-- =============================================================================
-- SECTION 11 : USERS, ROLES AND GRANT  [DCL]  LAB 6
-- =============================================================================
DROP USER IF EXISTS 'ram.teller'@'localhost';
DROP USER IF EXISTS 'sita.auditor'@'localhost';
DROP ROLE IF EXISTS 'teller_role', 'auditor_role';

CREATE ROLE 'teller_role', 'auditor_role';

-- A teller may read and add ledger rows, change ONLY balance and status of an
-- account (column-level right), and see customers only through the masked view.
GRANT SELECT, INSERT ON txn TO 'teller_role';
GRANT SELECT, UPDATE (balance, status) ON account TO 'teller_role';
GRANT SELECT ON v_customer_masked TO 'teller_role';
-- An auditor may read everything and write nothing.
GRANT SELECT ON * TO 'auditor_role';

CREATE USER 'ram.teller'@'localhost'   IDENTIFIED BY 'Lab_Only_Pass_123!';
CREATE USER 'sita.auditor'@'localhost' IDENTIFIED BY 'Lab_Only_Pass_456!';
GRANT 'teller_role'  TO 'ram.teller'@'localhost';
GRANT 'auditor_role' TO 'sita.auditor'@'localhost';
SET DEFAULT ROLE ALL TO 'ram.teller'@'localhost', 'sita.auditor'@'localhost';

SHOW GRANTS FOR 'ram.teller'@'localhost' USING 'teller_role';

-- NOW open a SECOND connection logged in as ram.teller (password above) and try:
--   SELECT first_name FROM customer;                           -- ERROR 1142 denied (raw KYC table)
--   SELECT * FROM v_customer_masked LIMIT 1;                   -- allowed
--   UPDATE account SET balance = balance WHERE account_id = 1; -- allowed (column right)
--   UPDATE account SET account_no = 'X' WHERE account_id = 1;  -- ERROR 1143 denied (column not granted)
--   DELETE FROM txn WHERE txn_id = 1;                          -- ERROR 1142 denied
--   DROP TABLE txn;                                            -- ERROR 1142 denied
-- and as sita.auditor:
--   SELECT COUNT(*) FROM customer;                             -- allowed
--   INSERT INTO branch (branch_code,name,district,opened_on) VALUES ('Z','Z','Z','2026-01-01');  -- ERROR 1142 denied

-- Take a right back, then give it again:
REVOKE INSERT ON txn FROM 'teller_role';
GRANT  INSERT ON txn TO   'teller_role';
-- Who am I?   SELECT CURRENT_USER(), CURRENT_ROLE(),
-- Remember: the second connection (ram.teller) must first choose the database: USE your_database_name,

-- =============================================================================
-- SECTION 13 : STORED PROCEDURE: A SAFE MONEY TRANSFER  [TCL]  LAB 6
-- =============================================================================
DROP PROCEDURE IF EXISTS transfer_funds;
DELIMITER //
CREATE PROCEDURE transfer_funds(
  IN p_from   BIGINT UNSIGNED,     -- account to take money from
  IN p_to     BIGINT UNSIGNED,     -- account to give money to
  IN p_amount DECIMAL(15,2),
  IN p_note   VARCHAR(140))
BEGIN
  DECLARE v_bal DECIMAL(15,2);
  DECLARE v_ref VARCHAR(20);
  -- On ANY SQL error: undo everything and re-raise the error to the caller.
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN ROLLBACK; RESIGNAL; END;

  -- 1. validate the request
  IF p_amount <= 0 OR p_from = p_to THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Invalid transfer request';
  END IF;

  START TRANSACTION;
  -- 2. lock BOTH rows in a fixed order (smaller id first) so two simultaneous
  --    transfers can never deadlock each other or spend the same money twice.
  SELECT balance INTO v_bal FROM account WHERE account_id = LEAST(p_from, p_to)    FOR UPDATE;
  SELECT balance INTO v_bal FROM account WHERE account_id = GREATEST(p_from, p_to) FOR UPDATE;
  SELECT balance INTO v_bal FROM account WHERE account_id = p_from;

  -- 3. enough money?
  IF v_bal < p_amount THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient funds';
  END IF;

  -- 4. move the money and write the ledger (both rows share one reference number)
  SET v_ref = CONCAT('TRF-', DATE_FORMAT(NOW(), '%m%d%H%i%s'));
  UPDATE account SET balance = balance - p_amount WHERE account_id = p_from;
  UPDATE account SET balance = balance + p_amount WHERE account_id = p_to;
  INSERT INTO txn (account_id, txn_type, amount, balance_after, channel, reference_no, narration)
    SELECT p_from, 'TRANSFER_OUT', p_amount, balance, 'MOBILE', v_ref, p_note
    FROM account WHERE account_id = p_from;
  INSERT INTO txn (account_id, txn_type, amount, balance_after, channel, reference_no, narration)
    SELECT p_to, 'TRANSFER_IN', p_amount, balance, 'MOBILE', v_ref, p_note
    FROM account WHERE account_id = p_to;
  COMMIT;
END //
DELIMITER ;

CALL transfer_funds(1, 2, 2000.00, 'Lunch money');       -- works
SELECT account_id, txn_type, amount, balance_after, narration FROM txn WHERE narration = 'Lunch money';
SELECT account_id, balance FROM account WHERE account_id IN (1, 2);   -- 85,450 and 256,500
-- EXPECT ERROR 1644 (Insufficient funds):       CALL transfer_funds(1, 2, 999999.00, 'Too much');
-- EXPECT ERROR 1644 (Invalid transfer request): CALL transfer_funds(1, 1, 10.00, 'Same account');

-- Re-run the health check from SECTION 6: every account must STILL say OK.
SELECT a.account_id, a.balance,
       SUM(CASE WHEN t.txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN t.amount ELSE -t.amount END) AS ledger_total,
       IF(a.balance = SUM(CASE WHEN t.txn_type IN ('DEPOSIT','TRANSFER_IN','INTEREST') THEN t.amount ELSE -t.amount END),
          'OK', 'MISMATCH') AS check_result
FROM   account a JOIN txn t ON t.account_id = a.account_id
GROUP  BY a.account_id, a.balance
ORDER  BY a.account_id;
-- =============================================================================
-- SECTION 14 : TRIGGER: AN AUDIT TRAIL  LAB 6
-- =============================================================================
DROP TRIGGER IF EXISTS trg_account_status_audit;
DROP TABLE IF EXISTS account_status_log;
CREATE TABLE account_status_log (
  log_id      BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
  account_id  BIGINT UNSIGNED NOT NULL,
  old_status  VARCHAR(10)     NOT NULL,
  new_status  VARCHAR(10)     NOT NULL,
  changed_by  VARCHAR(80)     NOT NULL,
  changed_at  TIMESTAMP       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id)
) ENGINE = InnoDB;

DELIMITER //
CREATE TRIGGER trg_account_status_audit
AFTER UPDATE ON account
FOR EACH ROW
BEGIN
  IF NEW.status <> OLD.status THEN                       -- log only real status changes
    INSERT INTO account_status_log (account_id, old_status, new_status, changed_by)
    VALUES (OLD.account_id, OLD.status, NEW.status, CURRENT_USER());
  END IF;
END //
DELIMITER ;

UPDATE account SET status = 'FROZEN' WHERE account_id = 7;
SELECT account_id, old_status, new_status, changed_by FROM account_status_log;   -- ACTIVE -> FROZEN, by whom
UPDATE account SET status = 'ACTIVE' WHERE account_id = 7;                        -- put it back (also logged)
SELECT account_id, old_status, new_status FROM account_status_log;                -- now 2 log rows
-- =============================================================================
-- SECTION 16 : CLEAN UP (optional: remove the lab users and roles when you are finished)
-- =============================================================================
-- DROP USER IF EXISTS 'ram.teller'@'localhost',
-- DROP USER IF EXISTS 'sita.auditor'@'localhost',
-- DROP ROLE IF EXISTS 'teller_role', 'auditor_role',
SELECT 'Extras done. Users ram.teller and sita.auditor are ready for the lab.' AS finished;