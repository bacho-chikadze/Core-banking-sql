-- 1. ფილიალები
CREATE TABLE branches (
    branch_id    SERIAL PRIMARY KEY,
    branch_code  VARCHAR(10)  UNIQUE NOT NULL CHECK (LENGTH(TRIM(branch_code)) >= 2),
    branch_name  VARCHAR(100) NOT NULL CHECK (LENGTH(TRIM(branch_name)) >= 3),
    city         VARCHAR(50)  NOT NULL,
    address      VARCHAR(150) NOT NULL,
    is_deleted   BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 2. კლიენტები
CREATE TABLE customers (
    customer_id     SERIAL PRIMARY KEY,
    first_name      VARCHAR(50)  NOT NULL CHECK (LENGTH(TRIM(first_name)) >= 2),
    last_name       VARCHAR(50)  NOT NULL CHECK (LENGTH(TRIM(last_name)) >= 2),
    personal_number VARCHAR(11)  UNIQUE NOT NULL CHECK (personal_number ~ '^[0-9]{11}$'),
    email           VARCHAR(100) UNIQUE NOT NULL CHECK (email LIKE '%@%.%'),
    phone           VARCHAR(20)  NOT NULL,
    is_deleted      BOOLEAN      NOT NULL DEFAULT FALSE,
    created_at      TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 3. Many-to-Many: კლიენტები <-> ფილიალები
CREATE TABLE customer_branches (
    customer_branch_id SERIAL PRIMARY KEY,
    customer_id        INT NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    branch_id          INT NOT NULL REFERENCES branches(branch_id) ON DELETE RESTRICT,
    relation_type      VARCHAR(20) NOT NULL DEFAULT 'PRIMARY'
                       CHECK (relation_type IN ('PRIMARY', 'SECONDARY', 'ADVISORY')),
    is_deleted         BOOLEAN NOT NULL DEFAULT FALSE,
    assigned_at        TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (customer_id, branch_id)
);

-- 4. ანგარიშები (1:N branches-დან და 1:N customers-დან)
CREATE TABLE accounts (
    account_id  SERIAL PRIMARY KEY,
    customer_id INT NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    branch_id   INT NOT NULL REFERENCES branches(branch_id) ON DELETE RESTRICT,
    iban        VARCHAR(22) UNIQUE NOT NULL CHECK (LENGTH(iban) >= 15),
    currency    VARCHAR(3)  NOT NULL CHECK (currency IN ('GEL', 'USD', 'EUR')),
    balance     NUMERIC(15, 2) NOT NULL DEFAULT 0.00 CHECK (balance >= 0),
    status      VARCHAR(20) NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'FROZEN', 'CLOSED')),
    is_deleted  BOOLEAN     NOT NULL DEFAULT FALSE,
    opened_at   TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 5. სესხები (1:N customers-დან)
CREATE TABLE loans (
    loan_id           SERIAL PRIMARY KEY,
    customer_id       INT NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    principal_amount  NUMERIC(15, 2) NOT NULL CHECK (principal_amount > 0),
    interest_rate     NUMERIC(5, 2)  NOT NULL CHECK (interest_rate > 0 AND interest_rate <= 100),
    remaining_balance NUMERIC(15, 2) NOT NULL CHECK (remaining_balance >= 0),
    status            VARCHAR(20)    NOT NULL DEFAULT 'ACTIVE' CHECK (status IN ('ACTIVE', 'PAID_OFF', 'DEFAULTED')),
    start_date        DATE           NOT NULL DEFAULT CURRENT_DATE,
    end_date          DATE           NOT NULL,
    is_deleted        BOOLEAN        NOT NULL DEFAULT FALSE,
    CHECK (end_date > start_date)
);

-- 6. ტრანზაქციები (1:N accounts-დან)
CREATE TABLE transactions (
    transaction_id   SERIAL PRIMARY KEY,
    from_account_id  INT REFERENCES accounts(account_id) ON DELETE RESTRICT,
    to_account_id    INT REFERENCES accounts(account_id) ON DELETE RESTRICT,
    amount           NUMERIC(15, 2) NOT NULL CHECK (amount > 0),
    currency         VARCHAR(3)     NOT NULL CHECK (currency IN ('GEL', 'USD', 'EUR')),
    transaction_type VARCHAR(20)    NOT NULL CHECK (transaction_type IN ('TRANSFER', 'DEPOSIT', 'WITHDRAWAL')),
    status           VARCHAR(20)    NOT NULL DEFAULT 'COMPLETED' CHECK (status IN ('PENDING', 'COMPLETED', 'FAILED')),
    is_deleted       BOOLEAN        NOT NULL DEFAULT FALSE,
    created_at       TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CHECK (from_account_id IS NOT NULL OR to_account_id IS NOT NULL)
);

-- 7. აუდიტის ლოგები
CREATE TABLE audit_logs (
    log_id      SERIAL PRIMARY KEY,
    table_name  VARCHAR(50) NOT NULL CHECK (LENGTH(TRIM(table_name)) >= 2),
    action_type VARCHAR(20) NOT NULL CHECK (action_type IN ('INSERT', 'UPDATE', 'DELETE', 'TRANSFER')),
    record_id   INT         NOT NULL CHECK (record_id > 0),
    changed_by  VARCHAR(50) NOT NULL DEFAULT CURRENT_USER,
    is_deleted  BOOLEAN     NOT NULL DEFAULT FALSE,
    changed_at  TIMESTAMP   NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- სატესტო მონაცემები
INSERT INTO branches (branch_code, branch_name, city, address) VALUES
('SAB01', 'საბურთალოს ფილიალი', 'თბილისი', 'პეკინის გამზ. 14'),
('VAK02', 'ვაკის ფილიალი', 'თბილისი', 'ჭავჭავაძის გამზ. 37'),
('BAT03', 'ბათუმის ცენტრალური', 'ბათუმი', 'მემედ აბაშიძის 25');

INSERT INTO customers (first_name, last_name, personal_number, email, phone) VALUES
('გიორგი', 'ბერიძე', '01001012345', 'g.beridze@example.com', '+995599112233'),
('ნინო', 'კაპანაძე', '01002054321', 'n.kapanadze@example.com', '+995577445566'),
('ლუკა', 'მაისურაძე', '01003098765', 'l.maisuradze@example.com', '+995595778899');

INSERT INTO customer_branches (customer_id, branch_id, relation_type) VALUES
(1, 1, 'PRIMARY'),
(1, 2, 'SECONDARY'),
(2, 2, 'PRIMARY');

INSERT INTO accounts (customer_id, branch_id, iban, currency, balance) VALUES
(1, 1, 'GE00BG0000000100000001', 'GEL', 5000.00),
(2, 2, 'GE00BG0000000200000001', 'GEL', 3200.00),
(3, 3, 'GE00BG0000000300000001', 'GEL', 850.00);

INSERT INTO loans (customer_id, principal_amount, interest_rate, remaining_balance, start_date, end_date) VALUES
(1, 15000.00, 12.50, 11200.00, '2026-01-15', '2028-01-15'),
(2, 5000.00, 14.00, 3800.00, '2026-05-01', '2027-05-01');

INSERT INTO transactions (from_account_id, to_account_id, amount, currency, transaction_type, status) VALUES
(NULL, 1, 1000.00, 'GEL', 'DEPOSIT', 'COMPLETED'),
(1, 2, 250.00, 'GEL', 'TRANSFER', 'COMPLETED'),
(2, 3, 150.00, 'GEL', 'TRANSFER', 'COMPLETED');

INSERT INTO audit_logs (table_name, action_type, record_id) VALUES
('accounts', 'INSERT', 1),
('transactions', 'TRANSFER', 2),
('loans', 'INSERT', 1);

-- VIEW (აქტიური ანგარიშების და კლიენტების შეჯამება)
CREATE OR REPLACE VIEW v_active_customer_accounts AS
SELECT
    a.account_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.personal_number,
    b.branch_name,
    a.iban,
    a.currency,
    a.balance,
    a.status
FROM accounts a
JOIN customers c ON a.customer_id = c.customer_id
JOIN branches b  ON a.branch_id = b.branch_id
WHERE a.is_deleted = FALSE
  AND c.is_deleted = FALSE
  AND b.is_deleted = FALSE;

--ტრანზაქცია (ატომური გადარიცხვა + აუდიტის ჩანაწერი)
BEGIN;

UPDATE accounts
SET balance = balance - 300.00
WHERE account_id = 1
  AND is_deleted = FALSE
  AND status = 'ACTIVE'
  AND balance >= 300.00;

UPDATE accounts
SET balance = balance + 300.00
WHERE account_id = 2
  AND is_deleted = FALSE
  AND status = 'ACTIVE';

INSERT INTO transactions (from_account_id, to_account_id, amount, currency, transaction_type, status)
VALUES (1, 2, 300.00, 'GEL', 'TRANSFER', 'COMPLETED');

INSERT INTO audit_logs (table_name, action_type, record_id)
VALUES ('transactions', 'TRANSFER', currval('transactions_transaction_id_seq'));

COMMIT;

--შემოწმება
-- 1. ჩანაწერების რაოდენობა 7-ვე ცხრილში (აქტიური / წაშლილი)
SELECT 'branches' AS tbl, COUNT(*) FILTER (WHERE is_deleted = FALSE) AS active_rows, COUNT(*) AS total_rows FROM branches
UNION ALL SELECT 'customers', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM customers
UNION ALL SELECT 'customer_branches', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM customer_branches
UNION ALL SELECT 'accounts', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM accounts
UNION ALL SELECT 'loans', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM loans
UNION ALL SELECT 'transactions', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM transactions
UNION ALL SELECT 'audit_logs', COUNT(*) FILTER (WHERE is_deleted = FALSE), COUNT(*) FROM audit_logs;

-- 2. VIEW-ს გადამოწმება (აქტიური ანგარიშები და გადარიცხვის შემდგომი ბალანსები)
SELECT *
FROM v_active_customer_accounts
ORDER BY account_id;

-- 3. ტრანზაქციების ლოგი (საწყისი ჩანაწერები + 300.00 GEL TRANSFER)
SELECT transaction_id, from_account_id, to_account_id, amount, currency, transaction_type, status, created_at
FROM transactions
ORDER BY transaction_id;

-- 4. აუდიტის ლოგები და ბოლო TRANSFER-ის მიბმა
SELECT log_id, table_name, action_type, record_id, changed_by, changed_at
FROM audit_logs
ORDER BY log_id;

-- 5. ბალანსის ლოგიკური გადამოწმება (თუ არცერთი ანგარიში არ არის უარყოფითი/წაშლილი)
SELECT account_id, iban, status, balance, is_deleted
FROM accounts
WHERE balance < 0 OR is_deleted = TRUE;

-- 6. M:N კავშირი (customer_branches) და 1:N სესხები (loans)
SELECT
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    b.branch_code,
    b.branch_name,
    cb.relation_type
FROM customer_branches cb
JOIN customers c ON cb.customer_id = c.customer_id
JOIN branches b  ON cb.branch_id = b.branch_id
WHERE cb.is_deleted = FALSE
ORDER BY c.customer_id, b.branch_id;

SELECT loan_id, customer_id, principal_amount, remaining_balance, interest_rate, status
FROM loans
WHERE is_deleted = FALSE
ORDER BY loan_id;

-- 7. სქემის ობიექტების გადამოწმება (7 ცხრილი + 1 VIEW)
SELECT table_name, table_type
FROM information_schema.tables
WHERE table_schema = 'public'
  AND table_name IN (
      'branches', 'customers', 'customer_branches',
      'accounts', 'loans', 'transactions', 'audit_logs',
      'v_active_customer_accounts'
  )
ORDER BY table_type, table_name;
