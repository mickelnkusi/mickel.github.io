CREATE SCHEMA Bankingsystem_DBP;

USE Bankingsystem_DBP;

CREATE TABLE Customers (
    customer_id    INT AUTO_INCREMENT PRIMARY KEY,
    first_name     VARCHAR(50)  NOT NULL,
    last_name      VARCHAR(50)  NOT NULL,
    date_of_birth  DATE         NOT NULL,
    email          VARCHAR(100) NOT NULL UNIQUE,
    phone          VARCHAR(20),
    address        VARCHAR(200),
    city           VARCHAR(80),
    created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);
CREATE TABLE Account_Types (
    type_id        INT AUTO_INCREMENT PRIMARY KEY,
    type_name      VARCHAR(30)   NOT NULL UNIQUE,
    interest_rate  DECIMAL(5,2)  NOT NULL DEFAULT 0.00,
    min_balance    DECIMAL(12,2) NOT NULL DEFAULT 0.00,
    CONSTRAINT chk_acctype_rate CHECK (interest_rate BETWEEN 0 AND 100),
    CONSTRAINT chk_acctype_min  CHECK (min_balance >= 0)
);
CREATE TABLE Accounts (
    account_id      INT AUTO_INCREMENT PRIMARY KEY,
    account_number  VARCHAR(20)   NOT NULL UNIQUE,
    type_id         INT           NOT NULL,
    balance         DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    status          ENUM('Active','Frozen','Closed') NOT NULL DEFAULT 'Active',
    opened_date     DATE          NOT NULL,
    CONSTRAINT chk_accounts_balance CHECK (balance >= 0),
    CONSTRAINT fk_accounts_type
        FOREIGN KEY (type_id) REFERENCES Account_Types(type_id)
);
CREATE TABLE Account_Holders (
    account_id   INT NOT NULL,
    customer_id  INT NOT NULL,
    holder_role  ENUM('Primary','Joint') NOT NULL DEFAULT 'Primary',
    PRIMARY KEY (account_id, customer_id),
    CONSTRAINT fk_holders_account
        FOREIGN KEY (account_id)  REFERENCES Accounts(account_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_holders_customer
        FOREIGN KEY (customer_id) REFERENCES Customers(customer_id)
);
CREATE TABLE Transactions (
    transaction_id      INT AUTO_INCREMENT PRIMARY KEY,
    account_id          INT           NOT NULL,
    transaction_type    ENUM('Deposit','Withdrawal','Transfer_In','Transfer_Out',
                             'Loan_Disbursement','Loan_Payment') NOT NULL,
    amount              DECIMAL(12,2) NOT NULL,
    balance_after       DECIMAL(14,2) NOT NULL DEFAULT 0.00,
    related_account_id  INT           NULL,
    description         VARCHAR(200),
    created_at          TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_tx_amount CHECK (amount > 0),
    CONSTRAINT fk_tx_account
        FOREIGN KEY (account_id)         REFERENCES Accounts(account_id),
    CONSTRAINT fk_tx_related
        FOREIGN KEY (related_account_id) REFERENCES Accounts(account_id)
);
CREATE TABLE Loan_Types (
    loan_type_id     INT AUTO_INCREMENT PRIMARY KEY,
    type_name        VARCHAR(30)   NOT NULL UNIQUE,
    annual_rate      DECIMAL(5,2)  NOT NULL,
    max_term_months  INT           NOT NULL,
    max_amount       DECIMAL(12,2) NOT NULL,
    CONSTRAINT chk_loantype_rate CHECK (annual_rate >= 0),
    CONSTRAINT chk_loantype_term CHECK (max_term_months > 0),
    CONSTRAINT chk_loantype_max  CHECK (max_amount > 0)
);
CREATE TABLE Loans (
    loan_id          INT AUTO_INCREMENT PRIMARY KEY,
    customer_id      INT           NOT NULL,
    account_id       INT           NOT NULL,
    loan_type_id     INT           NOT NULL,
    principal        DECIMAL(12,2) NOT NULL,
    annual_rate      DECIMAL(5,2)  NOT NULL,
    term_months      INT           NOT NULL,
    monthly_payment  DECIMAL(12,2) NOT NULL,
    total_repayable  DECIMAL(14,2) NOT NULL,
    start_date       DATE          NOT NULL,
    status           ENUM('Active','Paid','Defaulted') NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_loans_principal CHECK (principal > 0),
    CONSTRAINT chk_loans_term      CHECK (term_months > 0),
    CONSTRAINT fk_loans_customer
        FOREIGN KEY (customer_id)  REFERENCES Customers(customer_id),
    CONSTRAINT fk_loans_account
        FOREIGN KEY (account_id)   REFERENCES Accounts(account_id),
    CONSTRAINT fk_loans_type
        FOREIGN KEY (loan_type_id) REFERENCES Loan_Types(loan_type_id)
);
CREATE TABLE Loan_Payments (
    payment_id      INT AUTO_INCREMENT PRIMARY KEY,
    loan_id         INT           NOT NULL,
    transaction_id  INT           NULL UNIQUE,
    amount          DECIMAL(12,2) NOT NULL,
    payment_date    DATE          NOT NULL,
    CONSTRAINT chk_lp_amount CHECK (amount > 0),
    CONSTRAINT fk_lp_loan
        FOREIGN KEY (loan_id)        REFERENCES Loans(loan_id),
    CONSTRAINT fk_lp_transaction
        FOREIGN KEY (transaction_id) REFERENCES Transactions(transaction_id)
);
CREATE TABLE Account_Status_Log (
    log_id      INT AUTO_INCREMENT PRIMARY KEY,
    account_id  INT         NOT NULL,
    old_status  VARCHAR(10) NOT NULL,
    new_status  VARCHAR(10) NOT NULL,
    changed_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);


CREATE INDEX idx_customers_name ON Customers (last_name, first_name);
CREATE INDEX idx_tx_account_date ON Transactions (account_id, created_at);
CREATE INDEX idx_tx_type_date ON Transactions (transaction_type, created_at);
CREATE INDEX idx_accounts_status ON Accounts (status);
CREATE INDEX idx_loans_status    ON Loans (status);
CREATE INDEX idx_lp_loan_date ON Loan_Payments (loan_id, payment_date);