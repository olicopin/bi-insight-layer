-- =============================================================================
-- Mock Data Warehouse: E-Commerce Company
-- =============================================================================
-- Simulates a mid-size e-commerce company's data warehouse with:
--   - Fact tables: orders, order_items, page_views
--   - Dimension tables: customers, products, categories, regions
--   - Known data quality issues (for testing detection)
--   - Realistic data patterns (for anomaly detection testing)
-- =============================================================================

-- ---------------------------------------------------------------------------
-- DIMENSION TABLES
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS dim_categories (
    category_id   SERIAL PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    parent_id     INTEGER REFERENCES dim_categories(category_id),
    created_at    TIMESTAMP DEFAULT NOW(),
    updated_at    TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS dim_regions (
    region_id    SERIAL PRIMARY KEY,
    region_name  VARCHAR(100) NOT NULL,
    country      VARCHAR(100) NOT NULL,
    timezone     VARCHAR(50),
    created_at   TIMESTAMP DEFAULT NOW(),
    updated_at   TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS dim_customers (
    customer_id   SERIAL PRIMARY KEY,
    email         VARCHAR(255),
    first_name    VARCHAR(100),
    last_name     VARCHAR(100),
    region_id     INTEGER REFERENCES dim_regions(region_id),
    signup_date   DATE,
    customer_tier VARCHAR(20) DEFAULT 'standard',
    is_active     BOOLEAN DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT NOW(),
    updated_at    TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS dim_products (
    product_id    SERIAL PRIMARY KEY,
    product_name  VARCHAR(255) NOT NULL,
    category_id   INTEGER REFERENCES dim_categories(category_id),
    price         NUMERIC(10,2),
    cost          NUMERIC(10,2),
    sku           VARCHAR(50),
    is_active     BOOLEAN DEFAULT TRUE,
    created_at    TIMESTAMP DEFAULT NOW(),
    updated_at    TIMESTAMP DEFAULT NOW()
);

-- ---------------------------------------------------------------------------
-- FACT TABLES
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS fact_orders (
    order_id      SERIAL PRIMARY KEY,
    customer_id   INTEGER REFERENCES dim_customers(customer_id),
    region_id     INTEGER REFERENCES dim_regions(region_id),
    order_date    TIMESTAMP NOT NULL,
    status        VARCHAR(20) NOT NULL,
    total_amount  NUMERIC(12,2),
    discount      NUMERIC(10,2) DEFAULT 0,
    shipping_cost NUMERIC(10,2) DEFAULT 0,
    payment_method VARCHAR(30),
    created_at    TIMESTAMP DEFAULT NOW(),
    updated_at    TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fact_order_items (
    item_id      SERIAL PRIMARY KEY,
    order_id     INTEGER REFERENCES fact_orders(order_id),
    product_id   INTEGER REFERENCES dim_products(product_id),
    quantity     INTEGER NOT NULL,
    unit_price   NUMERIC(10,2) NOT NULL,
    line_total   NUMERIC(12,2) NOT NULL,
    created_at   TIMESTAMP DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS fact_page_views (
    view_id      SERIAL PRIMARY KEY,
    customer_id  INTEGER,
    page_url     VARCHAR(500),
    referrer     VARCHAR(500),
    device_type  VARCHAR(20),
    session_id   VARCHAR(100),
    viewed_at    TIMESTAMP NOT NULL,
    duration_sec INTEGER
);

-- ---------------------------------------------------------------------------
-- SEED: DIMENSIONS
-- ---------------------------------------------------------------------------

INSERT INTO dim_categories (category_name, parent_id) VALUES
    ('Electronics', NULL),
    ('Clothing', NULL),
    ('Home & Garden', NULL),
    ('Books', NULL),
    ('Laptops', 1),
    ('Phones', 1),
    ('Accessories', 1),
    ('Men', 2),
    ('Women', 2),
    ('Furniture', 3),
    ('Kitchen', 3),
    ('Fiction', 4),
    ('Non-Fiction', 4);

INSERT INTO dim_regions (region_name, country, timezone) VALUES
    ('North America', 'USA', 'America/New_York'),
    ('EMEA', 'Germany', 'Europe/Berlin'),
    ('EMEA', 'UK', 'Europe/London'),
    ('APAC', 'Japan', 'Asia/Tokyo'),
    ('LATAM', 'Brazil', 'America/Sao_Paulo');

INSERT INTO dim_products (product_name, category_id, price, cost, sku, is_active) VALUES
    ('ProBook Laptop 15"', 5, 1299.99, 850.00, 'ELEC-LAP-001', TRUE),
    ('ProBook Laptop 13"', 5, 999.99, 650.00, 'ELEC-LAP-002', TRUE),
    ('SmartPhone X1', 6, 899.99, 450.00, 'ELEC-PHN-001', TRUE),
    ('SmartPhone Lite', 6, 499.99, 250.00, 'ELEC-PHN-002', TRUE),
    ('USB-C Hub', 7, 49.99, 15.00, 'ELEC-ACC-001', TRUE),
    ('Wireless Mouse', 7, 29.99, 8.00, 'ELEC-ACC-002', TRUE),
    ('Classic T-Shirt', 8, 24.99, 8.00, 'CLO-MEN-001', TRUE),
    ('Denim Jacket', 8, 89.99, 35.00, 'CLO-MEN-002', TRUE),
    ('Summer Dress', 9, 59.99, 20.00, 'CLO-WOM-001', TRUE),
    ('Wool Sweater', 9, 69.99, 25.00, 'CLO-WOM-002', TRUE),
    ('Standing Desk', 10, 599.99, 300.00, 'HOME-FUR-001', TRUE),
    ('Bookshelf', 10, 199.99, 80.00, 'HOME-FUR-002', TRUE),
    ('Coffee Maker Pro', 11, 149.99, 60.00, 'HOME-KIT-001', TRUE),
    ('Knife Set', 11, 79.99, 30.00, 'HOME-KIT-002', TRUE),
    ('The Great Novel', 12, 14.99, 3.00, 'BOOK-FIC-001', TRUE),
    ('Mystery Thriller', 12, 12.99, 2.50, 'BOOK-FIC-002', TRUE),
    ('AI Handbook', 13, 39.99, 10.00, 'BOOK-NF-001', TRUE),
    ('Data Science Guide', 13, 34.99, 9.00, 'BOOK-NF-002', TRUE),
    -- Intentional data quality issue: inactive product with NULL price
    ('Discontinued Widget', 7, NULL, NULL, 'ELEC-ACC-OLD', FALSE),
    -- Intentional: duplicate SKU (data quality issue)
    ('USB-C Hub v2', 7, 54.99, 18.00, 'ELEC-ACC-001', TRUE);

-- ---------------------------------------------------------------------------
-- SEED: CUSTOMERS (100 customers across regions)
-- ---------------------------------------------------------------------------

INSERT INTO dim_customers (email, first_name, last_name, region_id, signup_date, customer_tier, is_active)
SELECT
    'user' || n || '@example.com',
    (ARRAY['Alice','Bob','Carol','David','Eva','Frank','Grace','Henry','Iris','Jack',
           'Kate','Leo','Maya','Noah','Olivia','Paul','Quinn','Rosa','Sam','Tina'])[1 + (n % 20)],
    (ARRAY['Smith','Jones','Brown','Wilson','Taylor','Clark','Lewis','Hall','Young','King'])[1 + (n % 10)],
    1 + (n % 5),
    DATE '2023-01-01' + (n * 3 || ' days')::INTERVAL,
    CASE WHEN n % 10 = 0 THEN 'premium' WHEN n % 5 = 0 THEN 'gold' ELSE 'standard' END,
    CASE WHEN n % 25 = 0 THEN FALSE ELSE TRUE END
FROM generate_series(1, 100) AS n;

-- Intentional data quality issue: customer with NULL email
INSERT INTO dim_customers (email, first_name, last_name, region_id, signup_date, customer_tier)
VALUES (NULL, 'Unknown', 'Customer', 1, '2024-01-15', 'standard');

-- Intentional: customer with future signup date (data quality issue)
INSERT INTO dim_customers (email, first_name, last_name, region_id, signup_date, customer_tier)
VALUES ('future@example.com', 'Future', 'Person', 2, '2027-06-01', 'standard');

-- ---------------------------------------------------------------------------
-- SEED: ORDERS (spanning 90 days, with realistic patterns)
-- ---------------------------------------------------------------------------

-- Generate ~2000 orders over the last 90 days with:
--   - Higher volume on weekdays
--   - A noticeable dip 10 days ago (anomaly for detection)
--   - A spike 5 days ago (anomaly for detection)
--   - Some orders with NULL total_amount (data quality issue)

INSERT INTO fact_orders (customer_id, region_id, order_date, status, total_amount, discount, shipping_cost, payment_method)
SELECT
    1 + (random() * 101)::INTEGER AS customer_id,
    1 + (random() * 4)::INTEGER AS region_id,
    NOW() - ((random() * 90)::INTEGER || ' days')::INTERVAL
         - ((random() * 23)::INTEGER || ' hours')::INTERVAL AS order_date,
    (ARRAY['completed','completed','completed','completed','shipped','processing','cancelled'])[1 + (random() * 6)::INTEGER] AS status,
    CASE
        WHEN random() < 0.02 THEN NULL  -- 2% NULL totals (data quality issue)
        ELSE ROUND((20 + random() * 1500)::NUMERIC, 2)
    END AS total_amount,
    CASE WHEN random() < 0.3 THEN ROUND((random() * 50)::NUMERIC, 2) ELSE 0 END AS discount,
    CASE WHEN random() < 0.5 THEN ROUND((5 + random() * 15)::NUMERIC, 2) ELSE 0 END AS shipping_cost,
    (ARRAY['credit_card','credit_card','credit_card','paypal','bank_transfer','crypto'])[1 + (random() * 5)::INTEGER] AS payment_method
FROM generate_series(1, 2000);

-- Anomaly: insert extra orders 5 days ago (spike)
INSERT INTO fact_orders (customer_id, region_id, order_date, status, total_amount, discount, shipping_cost, payment_method)
SELECT
    1 + (random() * 101)::INTEGER,
    1 + (random() * 4)::INTEGER,
    NOW() - INTERVAL '5 days' - ((random() * 23)::INTEGER || ' hours')::INTERVAL,
    'completed',
    ROUND((50 + random() * 800)::NUMERIC, 2),
    0,
    ROUND((5 + random() * 10)::NUMERIC, 2),
    'credit_card'
FROM generate_series(1, 150);

-- Anomaly: delete some orders from 10 days ago (dip)
DELETE FROM fact_orders
WHERE order_date::DATE = (CURRENT_DATE - 10)
  AND order_id > (SELECT MIN(order_id) FROM fact_orders WHERE order_date::DATE = (CURRENT_DATE - 10));

-- ---------------------------------------------------------------------------
-- SEED: ORDER ITEMS
-- ---------------------------------------------------------------------------

INSERT INTO fact_order_items (order_id, product_id, quantity, unit_price, line_total)
SELECT
    o.order_id,
    1 + (random() * 19)::INTEGER AS product_id,
    1 + (random() * 4)::INTEGER AS quantity,
    ROUND((10 + random() * 500)::NUMERIC, 2) AS unit_price,
    ROUND(((1 + (random() * 4)::INTEGER) * (10 + random() * 500))::NUMERIC, 2) AS line_total
FROM fact_orders o,
     generate_series(1, 1 + (random() * 3)::INTEGER);

-- ---------------------------------------------------------------------------
-- SEED: PAGE VIEWS (higher volume, lighter data)
-- ---------------------------------------------------------------------------

INSERT INTO fact_page_views (customer_id, page_url, referrer, device_type, session_id, viewed_at, duration_sec)
SELECT
    CASE WHEN random() < 0.3 THEN NULL ELSE (1 + (random() * 101)::INTEGER) END,
    (ARRAY['/home','/products','/products/detail','/cart','/checkout','/about','/blog','/search'])[1 + (random() * 7)::INTEGER],
    (ARRAY['google.com','facebook.com','twitter.com','direct','email',NULL])[1 + (random() * 5)::INTEGER],
    (ARRAY['desktop','mobile','tablet'])[1 + (random() * 2)::INTEGER],
    'sess_' || md5(random()::TEXT),
    NOW() - ((random() * 30)::INTEGER || ' days')::INTERVAL
         - ((random() * 1440)::INTEGER || ' minutes')::INTERVAL,
    CASE WHEN random() < 0.1 THEN NULL ELSE (1 + (random() * 300)::INTEGER) END
FROM generate_series(1, 10000);

-- ---------------------------------------------------------------------------
-- STALE TABLE (for freshness detection testing)
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS legacy_report_cache (
    cache_id    SERIAL PRIMARY KEY,
    report_name VARCHAR(100),
    cached_data TEXT,
    cached_at   TIMESTAMP
);

INSERT INTO legacy_report_cache (report_name, cached_data, cached_at) VALUES
    ('monthly_revenue', '{"revenue": 150000}', NOW() - INTERVAL '45 days'),
    ('weekly_users', '{"active_users": 3200}', NOW() - INTERVAL '45 days');

-- ---------------------------------------------------------------------------
-- ORPHANED TABLE (for schema intelligence testing)
-- ---------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS tmp_import_20240115 (
    id      SERIAL PRIMARY KEY,
    raw_col1 TEXT,
    raw_col2 TEXT,
    raw_col3 TEXT
);

INSERT INTO tmp_import_20240115 (raw_col1, raw_col2, raw_col3) VALUES
    ('some', 'old', 'import'),
    ('leftover', 'temp', 'data');

-- ---------------------------------------------------------------------------
-- SUMMARY
-- ---------------------------------------------------------------------------
-- Tables created:
--   dim_categories      (13 rows)
--   dim_regions          (5 rows)
--   dim_customers      (102 rows, with quality issues)
--   dim_products        (20 rows, with quality issues)
--   fact_orders       (~2100 rows, with anomalies and quality issues)
--   fact_order_items  (~4000+ rows)
--   fact_page_views   (10000 rows)
--   legacy_report_cache  (2 rows, stale data for freshness testing)
--   tmp_import_20240115  (2 rows, orphaned table for schema testing)
--
-- Intentional data quality issues for testing:
--   - NULL emails in dim_customers
--   - Future signup_date in dim_customers
--   - NULL price in dim_products
--   - Duplicate SKU in dim_products
--   - NULL total_amount in ~2% of fact_orders
--   - NULL customer_id in ~30% of fact_page_views
--   - NULL duration_sec in ~10% of fact_page_views
--
-- Intentional anomalies for testing:
--   - Order spike 5 days ago (~150 extra orders)
--   - Order dip 10 days ago (most orders deleted)
--   - Stale legacy_report_cache (45 days old)
--   - Orphaned tmp_import table
-- ---------------------------------------------------------------------------
