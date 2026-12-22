/* =====================================================================
   OLIST E-COMMERCE  |  MySQL DATA CLEANING PROJECT (start to finish)
   Plan: load raw CSVs as-is into stg_ (staging) tables  ->  profile the
   mess  ->  build clean, typed tables  ->  add keys  ->  validate.
   Run section by section (select the block, press Ctrl+Enter).
   ===================================================================== */


/* ---------------------------------------------------------------------
   STEP 0: ONE-TIME SETUP FOR LOAD DATA
   (a) Workbench: Connection -> Edit -> Advanced -> "Others" box, add:
         OPT_LOCAL_INFILE=1        then reconnect.
   (b) Run:
   --------------------------------------------------------------------- */
SET GLOBAL local_infile = 1;
SET SQL_SAFE_UPDATES = 0;


/* ---------------------------------------------------------------------
   STEP 1: CREATE DATABASE
   --------------------------------------------------------------------- */
DROP DATABASE IF EXISTS olist;
CREATE DATABASE olist CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE olist;


/* ---------------------------------------------------------------------
   STEP 2: STAGING TABLES (everything as text, so the import never fails)
   Zip codes stay text so leading zeros (01306) are not lost.
   --------------------------------------------------------------------- */
CREATE TABLE stg_customers (
  customer_id VARCHAR(50), customer_unique_id VARCHAR(50),
  customer_zip_code_prefix VARCHAR(10), customer_city VARCHAR(100), customer_state VARCHAR(10));

CREATE TABLE stg_sellers (
  seller_id VARCHAR(50), seller_zip_code_prefix VARCHAR(10),
  seller_city VARCHAR(100), seller_state VARCHAR(10));

CREATE TABLE stg_geolocation (
  geolocation_zip_code_prefix VARCHAR(10), geolocation_lat VARCHAR(30),
  geolocation_lng VARCHAR(30), geolocation_city VARCHAR(100), geolocation_state VARCHAR(10));

CREATE TABLE stg_orders (
  order_id VARCHAR(50), customer_id VARCHAR(50), order_status VARCHAR(30),
  order_purchase_timestamp VARCHAR(30), order_approved_at VARCHAR(30),
  order_delivered_carrier_date VARCHAR(30), order_delivered_customer_date VARCHAR(30),
  order_estimated_delivery_date VARCHAR(30));

CREATE TABLE stg_order_items (
  order_id VARCHAR(50), order_item_id VARCHAR(10), product_id VARCHAR(50),
  seller_id VARCHAR(50), shipping_limit_date VARCHAR(30),
  price VARCHAR(20), freight_value VARCHAR(20));

CREATE TABLE stg_order_payments (
  order_id VARCHAR(50), payment_sequential VARCHAR(10), payment_type VARCHAR(30),
  payment_installments VARCHAR(10), payment_value VARCHAR(20));

CREATE TABLE stg_order_reviews (
  review_id VARCHAR(50), order_id VARCHAR(50), review_score VARCHAR(5),
  review_comment_title TEXT, review_comment_message TEXT,
  review_creation_date VARCHAR(30), review_answer_timestamp VARCHAR(30));

CREATE TABLE stg_products (
  product_id VARCHAR(50), product_category_name VARCHAR(100),
  product_name_lenght VARCHAR(10), product_description_lenght VARCHAR(10),
  product_photos_qty VARCHAR(10), product_weight_g VARCHAR(10),
  product_length_cm VARCHAR(10), product_height_cm VARCHAR(10), product_width_cm VARCHAR(10));

CREATE TABLE stg_category_translation (
  product_category_name VARCHAR(100), product_category_name_english VARCHAR(100));


/* ---------------------------------------------------------------------
   STEP 3: LOAD THE CSV FILES
   >>> Change the folder path to where YOU unzipped olist_small.zip.
   >>> Windows: use forward slashes, e.g. C:/Users/Riddhi/Downloads/olist_small/
   --------------------------------------------------------------------- */
LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_customers_dataset.csv'
INTO TABLE stg_customers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_sellers_dataset.csv'
INTO TABLE stg_sellers CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_geolocation_dataset.csv'
INTO TABLE stg_geolocation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_orders_dataset.csv'
INTO TABLE stg_orders CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_order_items_dataset.csv'
INTO TABLE stg_order_items CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_order_payments_dataset.csv'
INTO TABLE stg_order_payments CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_order_reviews_dataset.csv'
INTO TABLE stg_order_reviews CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/olist_products_dataset.csv'
INTO TABLE stg_products CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

LOAD DATA LOCAL INFILE 'C:/Users/Riddhi/Downloads/olist_small/product_category_name_translation.csv'
INTO TABLE stg_category_translation CHARACTER SET utf8mb4
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

-- Check the row counts. Expected: 5000, 1222, 15000, 5000, 5712, 5237, 4980, 3844, 71
SELECT 'customers' t, COUNT(*) n FROM stg_customers UNION ALL
SELECT 'sellers', COUNT(*) FROM stg_sellers UNION ALL
SELECT 'geolocation', COUNT(*) FROM stg_geolocation UNION ALL
SELECT 'orders', COUNT(*) FROM stg_orders UNION ALL
SELECT 'order_items', COUNT(*) FROM stg_order_items UNION ALL
SELECT 'order_payments', COUNT(*) FROM stg_order_payments UNION ALL
SELECT 'order_reviews', COUNT(*) FROM stg_order_reviews UNION ALL
SELECT 'products', COUNT(*) FROM stg_products UNION ALL
SELECT 'category_translation', COUNT(*) FROM stg_category_translation;

-- If a count is wrong, the file probably has \r\n line endings: change '\n' to '\r\n' and reload.


/* ---------------------------------------------------------------------
   STEP 4: PROFILE THE MESS (what is wrong with the raw data?)
   Save the findings: they go into your README.
   --------------------------------------------------------------------- */

-- 4.1 Empty values in orders (they arrive as '' not NULL)
SELECT
  SUM(order_approved_at = '')              AS missing_approved,
  SUM(order_delivered_carrier_date = '')   AS missing_carrier,
  SUM(order_delivered_customer_date = '')  AS missing_delivered
FROM stg_orders;

-- 4.2 Empty values in products
SELECT SUM(product_category_name = '') AS missing_category,
       SUM(product_name_lenght = '')   AS missing_name_len,
       SUM(product_photos_qty = '')    AS missing_photos
FROM stg_products;

-- 4.3 Empty review titles and comments
SELECT SUM(review_comment_title = '') AS no_title,
       SUM(review_comment_message = '') AS no_message
FROM stg_order_reviews;

-- 4.4 Duplicate rows in geolocation
SELECT COUNT(*) - COUNT(DISTINCT geolocation_zip_code_prefix, geolocation_lat, geolocation_lng,
                                 geolocation_city, geolocation_state) AS duplicate_rows
FROM stg_geolocation;

-- 4.5 Duplicate review_id values
SELECT review_id, COUNT(*) c FROM stg_order_reviews GROUP BY review_id HAVING c > 1;

-- 4.6 Same customer, many customer_id (normal in Olist: customer_id is per order)
SELECT COUNT(*) AS repeat_unique_ids
FROM (SELECT customer_unique_id FROM stg_customers GROUP BY customer_unique_id HAVING COUNT(*) > 1) x;

-- 4.7 Messy text: spaces, mixed case, accents in city names
SELECT DISTINCT customer_city FROM stg_customers
WHERE customer_city <> TRIM(customer_city) OR customer_city <> LOWER(customer_city)
   OR customer_city REGEXP '[^a-z ]' LIMIT 50;

-- 4.8 Product categories with no English translation
SELECT DISTINCT p.product_category_name
FROM stg_products p LEFT JOIN stg_category_translation t USING (product_category_name)
WHERE p.product_category_name <> '' AND t.product_category_name IS NULL;

-- 4.9 Status values and illogical dates
SELECT order_status, COUNT(*) FROM stg_orders GROUP BY order_status;
SELECT COUNT(*) AS delivered_before_purchase FROM stg_orders
WHERE order_delivered_customer_date <> '' AND order_delivered_customer_date < order_purchase_timestamp;
SELECT COUNT(*) AS delivered_status_but_no_date FROM stg_orders
WHERE order_status = 'delivered' AND order_delivered_customer_date = '';

-- 4.10 Weird payments
SELECT payment_type, COUNT(*) FROM stg_order_payments GROUP BY payment_type;
SELECT COUNT(*) AS zero_value_payments FROM stg_order_payments WHERE CAST(payment_value AS DECIMAL(10,2)) = 0;

-- 4.11 Orphan check: rows pointing to things that do not exist
SELECT COUNT(*) AS items_without_order FROM stg_order_items i
LEFT JOIN stg_orders o USING (order_id) WHERE o.order_id IS NULL;


/* ---------------------------------------------------------------------
   STEP 5: BUILD CLEAN TABLES (correct data types + cleaning rules)
   Rules applied:
     - '' -> NULL
     - TRIM text, LOWER city names, UPPER state codes
     - text dates -> real DATETIME
     - numbers stored as numbers
     - fix column typo: lenght -> length
     - duplicates removed
   --------------------------------------------------------------------- */

-- 5.1 customers
CREATE TABLE customers (
  customer_id        CHAR(32) NOT NULL,
  customer_unique_id CHAR(32) NOT NULL,
  zip_code_prefix    CHAR(5),
  city               VARCHAR(100),
  state              CHAR(2),
  PRIMARY KEY (customer_id)
);
INSERT INTO customers
SELECT TRIM(customer_id), TRIM(customer_unique_id),
       LPAD(TRIM(customer_zip_code_prefix), 5, '0'),
       LOWER(TRIM(customer_city)), UPPER(TRIM(customer_state))
FROM stg_customers;

-- 5.2 sellers
CREATE TABLE sellers (
  seller_id       CHAR(32) NOT NULL,
  zip_code_prefix CHAR(5),
  city            VARCHAR(100),
  state           CHAR(2),
  PRIMARY KEY (seller_id)
);
INSERT INTO sellers
SELECT TRIM(seller_id), LPAD(TRIM(seller_zip_code_prefix), 5, '0'),
       LOWER(TRIM(seller_city)), UPPER(TRIM(seller_state))
FROM stg_sellers;

-- 5.3 geolocation (duplicates removed with DISTINCT)
CREATE TABLE geolocation (
  geo_id          INT AUTO_INCREMENT PRIMARY KEY,
  zip_code_prefix CHAR(5),
  lat             DOUBLE,
  lng             DOUBLE,
  city            VARCHAR(100),
  state           CHAR(2)
);
INSERT INTO geolocation (zip_code_prefix, lat, lng, city, state)
SELECT DISTINCT LPAD(TRIM(geolocation_zip_code_prefix), 5, '0'),
       CAST(geolocation_lat AS DOUBLE), CAST(geolocation_lng AS DOUBLE),
       LOWER(TRIM(geolocation_city)), UPPER(TRIM(geolocation_state))
FROM stg_geolocation;

-- 5.4 category translation + products
CREATE TABLE category_translation (
  category_name         VARCHAR(100) PRIMARY KEY,
  category_name_english VARCHAR(100)
);
INSERT INTO category_translation
SELECT TRIM(product_category_name), TRIM(product_category_name_english)
FROM stg_category_translation;

CREATE TABLE products (
  product_id           CHAR(32) PRIMARY KEY,
  category_name        VARCHAR(100),
  category_name_english VARCHAR(100),
  name_length          INT,
  description_length   INT,
  photos_qty           INT,
  weight_g             INT,
  length_cm            INT,
  height_cm            INT,
  width_cm             INT
);
INSERT INTO products
SELECT TRIM(p.product_id),
       COALESCE(NULLIF(TRIM(p.product_category_name), ''), 'unknown'),
       -- English name; if no translation exists, fall back to the Portuguese name
       COALESCE(t.product_category_name_english, NULLIF(TRIM(p.product_category_name), ''), 'unknown'),
       NULLIF(p.product_name_lenght, ''),
       NULLIF(p.product_description_lenght, ''),
       NULLIF(p.product_photos_qty, ''),
       NULLIF(p.product_weight_g, ''),
       NULLIF(p.product_length_cm, ''),
       NULLIF(p.product_height_cm, ''),
       NULLIF(p.product_width_cm, '')
FROM stg_products p
LEFT JOIN stg_category_translation t ON TRIM(p.product_category_name) = t.product_category_name;

-- 5.5 orders (text -> DATETIME, '' -> NULL)
CREATE TABLE orders (
  order_id                  CHAR(32) PRIMARY KEY,
  customer_id               CHAR(32) NOT NULL,
  order_status              VARCHAR(20),
  purchase_ts               DATETIME,
  approved_at               DATETIME,
  delivered_carrier_date    DATETIME,
  delivered_customer_date   DATETIME,
  estimated_delivery_date   DATETIME
);
INSERT INTO orders
SELECT TRIM(order_id), TRIM(customer_id), LOWER(TRIM(order_status)),
       STR_TO_DATE(NULLIF(order_purchase_timestamp, ''),        '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(order_approved_at, ''),               '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(order_delivered_carrier_date, ''),    '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(order_delivered_customer_date, ''),   '%Y-%m-%d %H:%i:%s'),
       STR_TO_DATE(NULLIF(order_estimated_delivery_date, ''),   '%Y-%m-%d %H:%i:%s')
FROM stg_orders;

-- 5.6 order_items
CREATE TABLE order_items (
  order_id            CHAR(32) NOT NULL,
  order_item_id       INT NOT NULL,
  product_id          CHAR(32) NOT NULL,
  seller_id           CHAR(32) NOT NULL,
  shipping_limit_date DATETIME,
  price               DECIMAL(10,2),
  freight_value       DECIMAL(10,2),
  PRIMARY KEY (order_id, order_item_id)
);
INSERT INTO order_items
SELECT TRIM(order_id), order_item_id, TRIM(product_id), TRIM(seller_id),
       STR_TO_DATE(NULLIF(shipping_limit_date, ''), '%Y-%m-%d %H:%i:%s'),
       price, freight_value
FROM stg_order_items;

-- 5.7 order_payments
CREATE TABLE order_payments (
  order_id         CHAR(32) NOT NULL,
  payment_sequential INT NOT NULL,
  payment_type     VARCHAR(30),
  installments     INT,
  payment_value    DECIMAL(10,2),
  PRIMARY KEY (order_id, payment_sequential)
);
INSERT INTO order_payments
SELECT TRIM(order_id), payment_sequential, LOWER(TRIM(payment_type)),
       payment_installments, payment_value
FROM stg_order_payments;

-- 5.8 order_reviews (duplicates removed with ROW_NUMBER, keeping the latest answer)
CREATE TABLE order_reviews (
  review_id         CHAR(32) NOT NULL,
  order_id          CHAR(32) NOT NULL,
  review_score      TINYINT,
  comment_title     VARCHAR(255),
  comment_message   TEXT,
  creation_date     DATETIME,
  answer_timestamp  DATETIME,
  PRIMARY KEY (review_id, order_id)
);
INSERT INTO order_reviews
SELECT review_id, order_id, review_score, comment_title, comment_message, creation_date, answer_timestamp
FROM (
  SELECT TRIM(review_id) AS review_id, TRIM(order_id) AS order_id, review_score,
         NULLIF(TRIM(review_comment_title), '')   AS comment_title,
         NULLIF(TRIM(review_comment_message), '') AS comment_message,
         STR_TO_DATE(NULLIF(review_creation_date, ''),   '%Y-%m-%d %H:%i:%s') AS creation_date,
         STR_TO_DATE(NULLIF(review_answer_timestamp, ''), '%Y-%m-%d %H:%i:%s') AS answer_timestamp,
         ROW_NUMBER() OVER (PARTITION BY TRIM(review_id), TRIM(order_id)
                            ORDER BY review_answer_timestamp DESC) AS rn
  FROM stg_order_reviews
) r
WHERE rn = 1;


/* ---------------------------------------------------------------------
   STEP 6: FIX BUSINESS-LOGIC PROBLEMS (add flags, do not delete evidence)
   --------------------------------------------------------------------- */
ALTER TABLE orders
  ADD COLUMN is_date_valid TINYINT DEFAULT 1,
  ADD COLUMN delivery_days INT;

-- delivered before it was purchased = invalid
UPDATE orders SET is_date_valid = 0
WHERE delivered_customer_date < purchase_ts
   OR delivered_carrier_date  < purchase_ts;

-- days taken to deliver
UPDATE orders
SET delivery_days = DATEDIFF(delivered_customer_date, purchase_ts)
WHERE delivered_customer_date IS NOT NULL;

-- Payments: flag zero-value payments (do not drop, just mark)
ALTER TABLE order_payments ADD COLUMN is_zero_value TINYINT DEFAULT 0;
UPDATE order_payments SET is_zero_value = 1 WHERE payment_value = 0;


/* ---------------------------------------------------------------------
   STEP 7: ADD FOREIGN KEYS (this also proves your data is consistent)
   --------------------------------------------------------------------- */
ALTER TABLE orders
  ADD CONSTRAINT fk_orders_customer FOREIGN KEY (customer_id) REFERENCES customers(customer_id);
ALTER TABLE order_items
  ADD CONSTRAINT fk_items_order   FOREIGN KEY (order_id)   REFERENCES orders(order_id),
  ADD CONSTRAINT fk_items_product FOREIGN KEY (product_id) REFERENCES products(product_id),
  ADD CONSTRAINT fk_items_seller  FOREIGN KEY (seller_id)  REFERENCES sellers(seller_id);
ALTER TABLE order_payments
  ADD CONSTRAINT fk_pay_order FOREIGN KEY (order_id) REFERENCES orders(order_id);
ALTER TABLE order_reviews
  ADD CONSTRAINT fk_rev_order FOREIGN KEY (order_id) REFERENCES orders(order_id);

-- Helpful indexes for the analysis queries later
CREATE INDEX idx_orders_purchase ON orders(purchase_ts);
CREATE INDEX idx_customers_unique ON customers(customer_unique_id);
CREATE INDEX idx_geo_zip ON geolocation(zip_code_prefix);


/* ---------------------------------------------------------------------
   STEP 8: VALIDATE (before vs after, put this in your README)
   --------------------------------------------------------------------- */
SELECT 'geolocation' t, (SELECT COUNT(*) FROM stg_geolocation) before_rows, (SELECT COUNT(*) FROM geolocation) after_rows
UNION ALL SELECT 'order_reviews', (SELECT COUNT(*) FROM stg_order_reviews), (SELECT COUNT(*) FROM order_reviews)
UNION ALL SELECT 'orders',        (SELECT COUNT(*) FROM stg_orders),        (SELECT COUNT(*) FROM orders)
UNION ALL SELECT 'products',      (SELECT COUNT(*) FROM stg_products),      (SELECT COUNT(*) FROM products);

-- No more empty strings / unknown categories?
SELECT COUNT(*) AS products_unknown_category FROM products WHERE category_name = 'unknown';
SELECT COUNT(*) AS orders_null_delivered FROM orders WHERE delivered_customer_date IS NULL;
SELECT COUNT(*) AS invalid_date_orders FROM orders WHERE is_date_valid = 0;

-- Data types are right?
DESCRIBE orders;

-- Quick smoke test: JOINs work end to end
SELECT c.state, COUNT(DISTINCT o.order_id) AS orders, ROUND(SUM(i.price), 2) AS revenue
FROM orders o
JOIN customers c   ON c.customer_id = o.customer_id
JOIN order_items i ON i.order_id = o.order_id
GROUP BY c.state
ORDER BY revenue DESC
LIMIT 5;


/* ---------------------------------------------------------------------
   STEP 9 (optional): drop staging tables once you are happy
   --------------------------------------------------------------------- */
-- DROP TABLE stg_customers, stg_sellers, stg_geolocation, stg_orders, stg_order_items,
--            stg_order_payments, stg_order_reviews, stg_products, stg_category_translation;

/* NEXT: write your 10-15 analysis queries (top customers, monthly revenue,
   repeat rate, best products) on the clean tables, with RANK(), CTEs and a
   running total. Document the business question above each query. */
