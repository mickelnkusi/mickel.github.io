USE Bankingsystem_DBP;

DELIMITER //

CREATE TRIGGER trg_customers_before_insert
BEFORE INSERT ON Customers
FOR EACH ROW
BEGIN
    IF TIMESTAMPDIFF(YEAR, NEW.date_of_birth, CURDATE()) < 18 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Customer must be at least 18 years old';
    END IF;
END //

CREATE TRIGGER trg_transactions_before_insert
BEFORE INSERT ON Transactions
FOR EACH ROW
BEGIN
    DECLARE v_balance DECIMAL(14,2);
    DECLARE v_status  VARCHAR(10);
    DECLARE v_min     DECIMAL(12,2);

    SELECT a.balance, a.status, t.min_balance
      INTO v_balance, v_status, v_min
      FROM Accounts a
      JOIN Account_Types t ON t.type_id = a.type_id
     WHERE a.account_id = NEW.account_id
      FOR UPDATE;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account does not exist';
    END IF;

    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Account is not active';
    END IF;

    IF NEW.transaction_type IN ('Deposit','Transfer_In','Loan_Disbursement') THEN
        SET NEW.balance_after = v_balance + NEW.amount;
    ELSEIF v_balance - NEW.amount < v_min THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Insufficient funds (minimum balance would be breached)';
    ELSE
        SET NEW.balance_after = v_balance - NEW.amount;
    END IF;
END //

CREATE TRIGGER trg_transactions_after_insert
AFTER INSERT ON Transactions
FOR EACH ROW
BEGIN
    UPDATE Accounts
       SET balance = NEW.balance_after
     WHERE account_id = NEW.account_id;
END //

CREATE TRIGGER trg_accounts_after_update
AFTER UPDATE ON Accounts
FOR EACH ROW
BEGIN
    IF OLD.status <> NEW.status THEN
        INSERT INTO Account_Status_Log (account_id, old_status, new_status)
        VALUES (OLD.account_id, OLD.status, NEW.status);
    END IF;
END //

CREATE TRIGGER trg_loan_payments_after_insert
AFTER INSERT ON Loan_Payments
FOR EACH ROW
BEGIN
    DECLARE v_paid  DECIMAL(14,2);
    DECLARE v_total DECIMAL(14,2);

    SELECT total_repayable INTO v_total
      FROM Loans WHERE loan_id = NEW.loan_id;

    SELECT COALESCE(SUM(amount), 0) INTO v_paid
      FROM Loan_Payments WHERE loan_id = NEW.loan_id;

    IF v_paid >= v_total THEN
        UPDATE Loans SET status = 'Paid' WHERE loan_id = NEW.loan_id;
    END IF;
END //

CREATE PROCEDURE sp_deposit(
    IN p_account  INT,
    IN p_amount   DECIMAL(12,2),
    IN p_desc     VARCHAR(200))
BEGIN
    INSERT INTO Transactions (account_id, transaction_type, amount, description)
    VALUES (p_account, 'Deposit', p_amount, p_desc);
END //

CREATE PROCEDURE sp_withdraw(
    IN p_account  INT,
    IN p_amount   DECIMAL(12,2),
    IN p_desc     VARCHAR(200))
BEGIN
    INSERT INTO Transactions (account_id, transaction_type, amount, description)
    VALUES (p_account, 'Withdrawal', p_amount, p_desc);
END //

CREATE PROCEDURE sp_transfer(
    IN p_from   INT,
    IN p_to     INT,
    IN p_amount DECIMAL(12,2),
    IN p_desc   VARCHAR(200))
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_from = p_to THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Cannot transfer to the same account';
    END IF;

    START TRANSACTION;
        INSERT INTO Transactions
            (account_id, transaction_type, amount, related_account_id, description)
        VALUES (p_from, 'Transfer_Out', p_amount, p_to, p_desc);

        INSERT INTO Transactions
            (account_id, transaction_type, amount, related_account_id, description)
        VALUES (p_to, 'Transfer_In', p_amount, p_from, p_desc);
    COMMIT;
END //

CREATE PROCEDURE sp_approve_loan(
    IN  p_customer   INT,
    IN  p_account    INT,
    IN  p_loan_type  INT,
    IN  p_principal  DECIMAL(12,2),
    IN  p_term       INT,
    OUT p_loan_id    INT)
BEGIN
    DECLARE v_rate     DECIMAL(5,2);
    DECLARE v_max_term INT;
    DECLARE v_max_amt  DECIMAL(12,2);
    DECLARE v_r        DECIMAL(18,10);
    DECLARE v_pmt      DECIMAL(12,2);

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    
     IF NOT EXISTS (SELECT 1 FROM Account_Holders
                    WHERE account_id = p_account AND customer_id = p_customer) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Customer is not a holder of this account';
    END IF;

    SELECT annual_rate, max_term_months, max_amount
      INTO v_rate, v_max_term, v_max_amt
      FROM Loan_Types WHERE loan_type_id = p_loan_type;

    IF v_rate IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Unknown loan type';
    END IF;
    IF p_principal > v_max_amt OR p_term > v_max_term THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Loan amount or term exceeds the limit for this loan type';
    END IF;
    
     SET v_r = v_rate / 1200;
    IF v_r = 0 THEN
        SET v_pmt = ROUND(p_principal / p_term, 2);
    ELSE
        SET v_pmt = ROUND(p_principal * v_r / (1 - POW(1 + v_r, -p_term)), 2);
    END IF;

    START TRANSACTION;
        INSERT INTO Loans
            (customer_id, account_id, loan_type_id, principal,
             annual_rate, term_months, monthly_payment, total_repayable, start_date)
        VALUES
            (p_customer, p_account, p_loan_type, p_principal,
             v_rate, p_term, v_pmt, v_pmt * p_term, CURDATE());

        SET p_loan_id = LAST_INSERT_ID();

        INSERT INTO Transactions (account_id, transaction_type, amount, description)
        VALUES (p_account, 'Loan_Disbursement', p_principal,
                CONCAT('Disbursement of loan #', p_loan_id));
    COMMIT;
END //

CREATE PROCEDURE sp_make_loan_payment(
    IN p_loan   INT,
    IN p_amount DECIMAL(12,2))
BEGIN
    DECLARE v_account INT;
    DECLARE v_status  VARCHAR(10);
    DECLARE v_tx      INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT account_id, status INTO v_account, v_status
      FROM Loans WHERE loan_id = p_loan;

    IF v_status IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan does not exist';
    END IF;
    IF v_status <> 'Active' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Loan is not active';
    END IF;

    START TRANSACTION;
        INSERT INTO Transactions (account_id, transaction_type, amount, description)
        VALUES (v_account, 'Loan_Payment', p_amount,
                CONCAT('Instalment for loan #', p_loan));

        SET v_tx = LAST_INSERT_ID();

        INSERT INTO Loan_Payments (loan_id, transaction_id, amount, payment_date)
        VALUES (p_loan, v_tx, p_amount, CURDATE());
    COMMIT;
END //

CREATE PROCEDURE sp_account_statement(
    IN p_account INT,
    IN p_from    DATE,
    IN p_to      DATE)
BEGIN
    SELECT t.transaction_id,
           t.created_at,
           t.transaction_type,
           t.amount,
           t.balance_after,
           t.description
      FROM Transactions t
     WHERE t.account_id = p_account
       AND t.created_at >= p_from
       AND t.created_at <  DATE_ADD(p_to, INTERVAL 1 DAY)
     ORDER BY t.created_at, t.transaction_id;
END //

DELIMITER ;

CREATE VIEW v_account_summary AS
SELECT a.account_id,
       a.account_number,
       t.type_name,
       GROUP_CONCAT(CONCAT(c.first_name, ' ', c.last_name)
                    ORDER BY h.holder_role SEPARATOR ', ') AS holders,
       a.balance,
       a.status
  FROM Accounts a
  JOIN Account_Types   t ON t.type_id     = a.type_id
  JOIN Account_Holders h ON h.account_id  = a.account_id
  JOIN Customers       c ON c.customer_id = h.customer_id
 GROUP BY a.account_id, a.account_number, t.type_name, a.balance, a.status;

CREATE VIEW v_loan_overview AS
SELECT l.loan_id,
       CONCAT(c.first_name, ' ', c.last_name)  AS customer,
       lt.type_name                            AS loan_type,
       l.principal,
       l.total_repayable,
       COALESCE(SUM(p.amount), 0)              AS total_paid,
       l.total_repayable - COALESCE(SUM(p.amount), 0) AS outstanding,
       l.status
  FROM Loans l
  JOIN Customers  c  ON c.customer_id   = l.customer_id
  JOIN Loan_Types lt ON lt.loan_type_id = l.loan_type_id
  LEFT JOIN Loan_Payments p ON p.loan_id = l.loan_id
 GROUP BY l.loan_id, c.first_name, c.last_name, lt.type_name,
          l.principal, l.total_repayable, l.status;