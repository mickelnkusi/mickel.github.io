USE Bankingsystem_DBP;

INSERT INTO Account_Types (type_name, interest_rate, min_balance) VALUES
('Savings',  2.50, 100.00),
('Checking', 0.10,   0.00),
('Business', 1.00, 500.00);

INSERT INTO Loan_Types (type_name, annual_rate, max_term_months, max_amount) VALUES
('Personal',  9.50,  60,  20000.00),
('Mortgage',  4.50, 300, 250000.00),
('Auto',      7.00,  84,  50000.00);

INSERT INTO Customers (first_name, last_name, date_of_birth, email, phone, address, city) VALUES
('James',    'Carter',   '1990-05-12', 'james.carter@mail.com',    '+12125550101', '245 Maple Street',          'New York'),
('Camille',  'Dubois',   '1995-09-30', 'camille.dubois@mail.com',  '+33612345601', '12 Rue de la Paix',         'Paris'),
('Michael',  'Johnson',  '1988-01-20', 'michael.johnson@mail.com', '+13125550103', '78 Oak Avenue',             'Chicago'),
('Emily',    'Johnson',  '1990-03-08', 'emily.johnson@mail.com',   '+13125550104', '78 Oak Avenue',             'Chicago'),
('Lucas',    'Martin',   '1985-11-02', 'lucas.martin@mail.com',    '+33478345605', '5 Rue Victor Hugo',         'Lyon'),
('Sophia',   'Williams', '1999-07-21', 'sophia.williams@mail.com', '+12125550106', '910 Pine Road',             'New York'),
('Antoine',  'Bernard',  '1978-02-14', 'antoine.bernard@mail.com', '+33142345607', '33 Avenue Jean Jaures',     'Paris'),
('Olivia',   'Brown',    '2001-12-05', 'olivia.brown@mail.com',    '+13125550108', '620 Lake Shore Drive',      'Chicago');

INSERT INTO Accounts (account_number, type_id, opened_date) VALUES
('ACC-10001', 1, '2026-03-10'),   
('ACC-10002', 2, '2026-03-12'),   
('ACC-10003', 1, '2026-04-02'),   
('ACC-10004', 2, '2026-06-01'),   
('ACC-10005', 2, '2026-04-15'),   
('ACC-10006', 1, '2026-05-03'),   
('ACC-10007', 3, '2026-05-20'),   
('ACC-10008', 1, '2026-03-05');   

INSERT INTO Account_Holders (account_id, customer_id, holder_role) VALUES
(1, 1, 'Primary'),
(2, 2, 'Primary'),
(3, 3, 'Primary'),
(3, 4, 'Joint'),
(4, 1, 'Primary'),
(5, 5, 'Primary'),
(6, 6, 'Primary'),
(7, 7, 'Primary'),
(8, 8, 'Primary');

INSERT INTO Transactions (account_id, transaction_type, amount, description, created_at) VALUES
(8, 'Deposit',    1500.00, 'Opening deposit', '2026-03-05 10:00:00'),
(1, 'Deposit',    5000.00, 'Opening deposit', '2026-03-10 11:30:00'),
(2, 'Deposit',    1200.00, 'Opening deposit', '2026-03-12 09:15:00'),
(3, 'Deposit',    8000.00, 'Opening deposit', '2026-04-02 14:00:00'),
(5, 'Deposit',    3000.00, 'Opening deposit', '2026-04-15 12:20:00'),
(6, 'Deposit',    2500.00, 'Opening deposit', '2026-05-03 16:45:00'),
(7, 'Deposit',   25000.00, 'Opening deposit', '2026-05-20 10:10:00'),
(4, 'Deposit',     700.00, 'Opening deposit', '2026-06-01 13:00:00'),
(1, 'Withdrawal',  300.00, 'ATM withdrawal',  '2026-06-18 18:05:00'),
(2, 'Withdrawal',  200.00, 'ATM withdrawal',  '2026-07-07 08:50:00'),
(7, 'Withdrawal', 4000.00, 'Supplier payment','2026-07-22 15:30:00'),
(3, 'Deposit',    1500.00, 'Salary',          '2026-08-05 09:00:00'),
(5, 'Withdrawal',  450.00, 'ATM withdrawal',  '2026-08-19 19:10:00'),
(6, 'Deposit',     800.00, 'Cash deposit',    '2026-09-10 11:00:00'),
(1, 'Deposit',    1200.00, 'Salary',          '2026-09-25 09:30:00'),
(4, 'Withdrawal',  150.00, 'ATM withdrawal',  '2026-10-04 17:40:00');

CALL sp_deposit (2, 600.00,  'Salary');
CALL sp_deposit (1, 2000.00, 'Bonus');
CALL sp_withdraw(5, 200.00,  'ATM withdrawal');
CALL sp_transfer(1, 4, 500.00, 'Move to checking');
CALL sp_transfer(3, 6, 250.00, 'Gift');

SELECT monthly_payment INTO @pmt1 FROM Loans WHERE loan_id = @loan1;
CALL sp_make_loan_payment(@loan1, @pmt1);
CALL sp_make_loan_payment(@loan1, @pmt1);
CALL sp_make_loan_payment(@loan1, @pmt1);

SELECT monthly_payment INTO @pmt2 FROM Loans WHERE loan_id = @loan2;
CALL sp_make_loan_payment(@loan2, @pmt2);
CALL sp_make_loan_payment(@loan2, @pmt2);

SELECT monthly_payment INTO @pmt3 FROM Loans WHERE loan_id = @loan3;
CALL sp_make_loan_payment(@loan3, @pmt3);

SELECT monthly_payment INTO @pmt4 FROM Loans WHERE loan_id = @loan4;
CALL sp_make_loan_payment(@loan4, @pmt4);   


SELECT * FROM v_account_summary;
SELECT * FROM v_loan_overview;