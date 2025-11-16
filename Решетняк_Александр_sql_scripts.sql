-- 1. СОЗДАНИЕ СТРУКТУРЫ ТАБЛИЦ
CREATE TABLE job_industry (
    industry_id SERIAL PRIMARY KEY,
    industry_name VARCHAR(100) UNIQUE NOT NULL
);

CREATE TABLE address_info (
    postcode VARCHAR(10) PRIMARY KEY,
    state VARCHAR(50) NOT NULL,
    country VARCHAR(50) NOT NULL
);

CREATE TABLE products (
    product_id INTEGER PRIMARY KEY,
    brand VARCHAR(100),
    product_line VARCHAR(50),
    product_class VARCHAR(50),
    product_size VARCHAR(50),
    list_price DECIMAL(10,2),
    standard_cost DECIMAL(10,2)
);

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    first_name VARCHAR(100),
    last_name VARCHAR(100),
    gender VARCHAR(10),
    DOB DATE,
    job_title VARCHAR(100),
    industry_id INTEGER,
    wealth_segment VARCHAR(50),
    deceased_indicator VARCHAR(1),
    owns_car VARCHAR(3),
    address VARCHAR(200),
    postcode VARCHAR(10),
    property_valuation INTEGER
);

CREATE TABLE transactions (
    transaction_id INTEGER PRIMARY KEY,
    product_id INTEGER,
    customer_id INTEGER,
    transaction_date TIMESTAMP,
    online_order BOOLEAN,
    order_status VARCHAR(50)
);

-- 2. ЗАГРУЗКА ДАННЫХ ИЗ CSV ТАБЛИЦ

-- Загрузка справочника индустрий (уникальные значения из cust_)
INSERT INTO job_industry (industry_name)
SELECT DISTINCT 
    CASE 
        WHEN job_industry_category = 'n/a' THEN 'Not Specified'
        WHEN job_industry_category = '' THEN 'Not Specified' 
        ELSE job_industry_category
    END as industry_name
FROM cust_;

-- Загрузка справочника адресов (уникальные комбинации)
INSERT INTO address_info (postcode, state, country)
SELECT DISTINCT postcode, state, country
FROM cust_;

-- Загрузка продуктов (уникальные по product_id с обработкой форматов)
INSERT INTO products (
    product_id, brand, product_line, product_class, 
    product_size, list_price, standard_cost
)
SELECT DISTINCT ON (product_id)
    product_id::integer,
    brand, 
    product_line,
    product_class,
    product_size,
    CAST(REPLACE(list_price, ',', '.') AS DECIMAL(10,2)),  -- замена запятых на точки
    CAST(REPLACE(standard_cost, ',', '.') AS DECIMAL(10,2))
FROM trsnsd
WHERE product_id IS NOT NULL
ORDER BY product_id, transaction_id;

-- Загрузка клиентов (с преобразованием типов и связью со справочниками)
INSERT INTO customers (
    customer_id, first_name, last_name, gender, DOB, 
    job_title, industry_id, wealth_segment, deceased_indicator,
    owns_car, address, postcode, property_valuation
)
SELECT 
    c.customer_id::integer,
    c.first_name,
    c.last_name, 
    c.gender,
    TO_DATE(c."DOB", 'DD.MM.YYYY'),  -- формат ДД.ММ.ГГГГ. В кавычках, потому что без них DBeaver ругается
    c.job_title,
    ji.industry_id,
    c.wealth_segment,
    c.deceased_indicator,
    c.owns_car,
    c.address,
    c.postcode,
    c.property_valuation::integer
FROM cust_ c
JOIN job_industry ji ON ji.industry_name = 
    CASE 
        WHEN c.job_industry_category = 'n/a' THEN 'Not Specified'
        WHEN c.job_industry_category = '' THEN 'Not Specified'
        ELSE c.job_industry_category
    END;

-- Загрузка транзакций (с преобразованием формата даты)
INSERT INTO transactions (
    transaction_id, product_id, customer_id, 
    transaction_date, online_order, order_status
)
SELECT 
    transaction_id::integer,
    product_id::integer,
    customer_id::integer,
    TO_TIMESTAMP(transaction_date, 'DD.MM.YYYY HH24:MI:SS'),  -- формат ДД.ММ.ГГГГ
    online_order::boolean,
    order_status
FROM trsnsd;

-- 3. СОЗДАНИЕ СВЯЗЕЙ МЕЖДУ ТАБЛИЦАМИ

-- Связь клиентов с индустриями
ALTER TABLE customers 
ADD CONSTRAINT fk_customers_industry 
FOREIGN KEY (industry_id) REFERENCES job_industry(industry_id);

-- Связь клиентов с адресами
ALTER TABLE customers 
ADD CONSTRAINT fk_customers_postcode 
FOREIGN KEY (postcode) REFERENCES address_info(postcode);

-- Связь транзакций с продуктами
ALTER TABLE transactions 
ADD CONSTRAINT fk_transactions_product 
FOREIGN KEY (product_id) REFERENCES products(product_id);

-- Связь транзакций с клиентами
ALTER TABLE transactions 
ADD CONSTRAINT fk_transactions_customer 
FOREIGN KEY (customer_id) REFERENCES customers(customer_id);
