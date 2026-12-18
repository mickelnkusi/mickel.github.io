USE Bankingsystem_DBP;

INSERT INTO Customers (first_name, last_name, date_of_birth, email, phone, address, city)
VALUES ('Hannah', 'Wilson', '1993-04-17', 'hannah.wilson@mail.com',
        '+12125550199', '42 Elm Street', 'New York');
SET @new_customer = LAST_INSERT_ID();

INSERT INTO Accounts (account_number, type_id, opened_date)
VALUES ('ACC-10009', 2, CURDATE());
SET @new_account = LAST_INSERT_ID();

INSERT INTO Account_Holders (account_id, customer_id)
VALUES (@new_account, @new_customer);

CALL sp_deposit(@new_account, 250.00, 'Opening deposit');

SELECT c.first_name, c.last_name,
       a.account_number, t.type_name, a.balance, a.status
  FROM Customers c
  JOIN Account_Holders h ON h.customer_id = c.customer_id
  JOIN Accounts a        ON a.account_id  = h.account_id
  JOIN Account_Types t   ON t.type_id     = a.type_id
 WHERE c.email = 'james.carter@mail.com';

CALL sp_account_statement(1, DATE_SUB(CURDATE(), INTERVAL 12 MONTH), CURDATE());

UPDATE Customers
   SET phone = '+33612345699', address = '8 Rue du Faubourg Saint-Honore'
 WHERE email = 'camille.dubois@mail.com';

UPDATE Accounts SET status = 'Frozen' WHERE account_number = 'ACC-10005';
UPDATE Accounts SET status = 'Active' WHERE account_number = 'ACC-10005';
SELECT * FROM Account_Status_Log;

UPDATE Account_Types SET interest_rate = interest_rate + 0.25
 WHERE type_name = 'Savings';

INSERT INTO Accounts (account_number, type_id, opened_date)
VALUES ('ACC-99999', 2, CURDATE());
INSERT INTO Account_Holders (account_id, customer_id)
VALUES (LAST_INSERT_ID(), 8);

DELETE FROM Accounts WHERE account_number = 'ACC-99999';
SELECT COUNT(*) AS should_be_zero
  FROM Accounts WHERE account_number = 'ACC-99999';

INSERT INTO Customers (first_name, last_name, date_of_birth, email)
VALUES ('Temp', 'Customer', '1990-01-01', 'temp.customer@mail.com');
DELETE FROM Customers WHERE email = 'temp.customer@mail.com';

SELECT * FROM v_account_summary WHERE holders LIKE '%,%';

SELECT t.transaction_id, t.created_at, t.transaction_type, t.amount,
       a.account_number,
       CONCAT(c.first_name, ' ', c.last_name) AS primary_holder
  FROM Transactions t
  JOIN Accounts a        ON a.account_id  = t.account_id
  JOIN Account_Holders h ON h.account_id  = a.account_id
                        AND h.holder_role = 'Primary'
  JOIN Customers c       ON c.customer_id = h.customer_id
 ORDER BY t.created_at DESC, t.transaction_id DESC
 LIMIT 15;

SELECT t.created_at, src.account_number AS from_account,
       dst.account_number AS to_account, t.amount
  FROM Transactions t
  JOIN Accounts src ON src.account_id = t.account_id
  JOIN Accounts dst ON dst.account_id = t.related_account_id
 WHERE t.transaction_type = 'Transfer_Out';

SELECT c.customer_id, c.first_name, c.last_name
  FROM Customers c
  LEFT JOIN Loans l ON l.customer_id = c.customer_id
 WHERE l.loan_id IS NULL;

SELECT l.loan_id, CONCAT(c.first_name, ' ', c.last_name) AS customer,
       lt.type_name, a.account_number,
       l.principal, l.monthly_payment, l.status
  FROM Loans l
  JOIN Customers  c  ON c.customer_id   = l.customer_id
  JOIN Loan_Types lt ON lt.loan_type_id = l.loan_type_id
  JOIN Accounts   a  ON a.account_id    = l.account_id;

SELECT c.city,
       COUNT(DISTINCT a.account_id) AS accounts,
       SUM(a.balance)               AS total_balance
  FROM Customers c
  JOIN Account_Holders h ON h.customer_id = c.customer_id
                        AND h.holder_role = 'Primary'
  JOIN Accounts a        ON a.account_id  = h.account_id
 GROUP BY c.city
 ORDER BY total_balance DESC;

SELECT t.type_name,
       COUNT(*)                 AS accounts,
       ROUND(AVG(a.balance), 2) AS avg_balance,
       MIN(a.balance)           AS min_balance,
       MAX(a.balance)           AS max_balance
  FROM Accounts a
  JOIN Account_Types t ON t.type_id = a.type_id
 GROUP BY t.type_id, t.type_name;

SELECT DATE_FORMAT(created_at, '%Y-%m') AS month,
       transaction_type,
       COUNT(*)    AS transactions,
       SUM(amount) AS total_amount
  FROM Transactions
 GROUP BY month, transaction_type
 ORDER BY month, transaction_type;

SELECT c.customer_id, c.first_name, c.last_name,
       SUM(a.balance) AS total_balance
  FROM Customers c
  JOIN Account_Holders h ON h.customer_id = c.customer_id
  JOIN Accounts a        ON a.account_id  = h.account_id
 GROUP BY c.customer_id, c.first_name, c.last_name
HAVING SUM(a.balance) > 5000
 ORDER BY total_balance DESC;

SELECT lt.type_name,
       COUNT(l.loan_id)             AS loans,
       SUM(l.principal)             AS total_lent,
       ROUND(AVG(l.annual_rate), 2) AS avg_rate
  FROM Loan_Types lt
  LEFT JOIN Loans l ON l.loan_type_id = lt.loan_type_id
 GROUP BY lt.loan_type_id, lt.type_name;

SELECT loan_id, customer, loan_type, total_repayable, total_paid, outstanding
  FROM v_loan_overview
 WHERE status = 'Active'
 ORDER BY outstanding DESC;

SELECT account_number, balance
  FROM Accounts
 WHERE balance > (SELECT AVG(balance) FROM Accounts)
 ORDER BY balance DESC;

SELECT c.first_name, c.last_name,
       SUM(t.amount) AS total_deposited,
       RANK() OVER (ORDER BY SUM(t.amount) DESC) AS deposit_rank
  FROM Customers c
  JOIN Account_Holders h ON h.customer_id = c.customer_id
  JOIN Transactions t    ON t.account_id  = h.account_id
 WHERE t.transaction_type = 'Deposit'
 GROUP BY c.customer_id, c.first_name, c.last_name;

SELECT a.account_number, MAX(t.created_at) AS last_activity
  FROM Accounts a
  LEFT JOIN Transactions t ON t.account_id = a.account_id
 WHERE a.status = 'Active'
 GROUP BY a.account_id, a.account_number
HAVING last_activity IS NULL
    OR last_activity < DATE_SUB(NOW(), INTERVAL 90 DAY);

SELECT t.transaction_id, a.account_number, t.transaction_type,
       t.amount, t.created_at
  FROM Transactions t
  JOIN Accounts a ON a.account_id = t.account_id
 WHERE t.transaction_type IN ('Withdrawal', 'Transfer_Out')
   AND t.amount >= 1000
 ORDER BY t.amount DESC;

SELECT c.first_name, c.last_name, COUNT(*) AS accounts
  FROM Customers c
  JOIN Account_Holders h ON h.customer_id = c.customer_id
 GROUP BY c.customer_id, c.first_name, c.last_name
HAVING COUNT(*) > 1;

SELECT created_at, transaction_type, amount,
       SUM(CASE WHEN transaction_type IN ('Deposit','Transfer_In','Loan_Disbursement')
                THEN amount ELSE -amount END)
           OVER (ORDER BY created_at, transaction_id) AS running_balance,
       balance_after
  FROM Transactions
 WHERE account_id = 1
 ORDER BY created_at, transaction_id;

SELECT customer,
       COUNT(*)         AS active_loans,
       SUM(outstanding) AS total_outstanding
  FROM v_loan_overview
 WHERE status = 'Active'
 GROUP BY customer
 ORDER BY total_outstanding DESC;

SELECT account_number, balance FROM Accounts WHERE account_id IN (2, 4);
CALL sp_transfer(2, 4, 100.00, 'Rent share');
SELECT account_number, balance FROM Accounts WHERE account_id IN (2, 4);

SELECT loan_id, status FROM Loans WHERE loan_id = 4;

EXPLAIN SELECT * FROM Transactions
         WHERE account_id = 1
           AND created_at BETWEEN '2026-01-01' AND '2026-12-31';
