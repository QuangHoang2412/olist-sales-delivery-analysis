-- =====================================================================
-- 03_check_load.sql
-- Purpose : Check that every table loaded completely
-- Run in  : DBeaver
-- How to read the result: "actual_rows" must equal "expected_rows".
--   Expected counts are the row counts of the original Kaggle files.
--   If a table shows 0 or a smaller number, that file did not load fully:
--   re-run its \copy line in psql and read the error message.
-- =====================================================================

SELECT 'orders' AS table_name, COUNT(*) AS actual_rows, 99441 AS expected_rows FROM raw.orders
UNION ALL SELECT 'customers',            COUNT(*), 99441   FROM raw.customers
UNION ALL SELECT 'order_items',          COUNT(*), 112650  FROM raw.order_items
UNION ALL SELECT 'order_payments',       COUNT(*), 103886  FROM raw.order_payments
UNION ALL SELECT 'order_reviews',        COUNT(*), 99224   FROM raw.order_reviews
UNION ALL SELECT 'products',             COUNT(*), 32951   FROM raw.products
UNION ALL SELECT 'sellers',              COUNT(*), 3095    FROM raw.sellers
UNION ALL SELECT 'category_translation', COUNT(*), 71      FROM raw.category_translation
UNION ALL SELECT 'geolocation',          COUNT(*), 1000163 FROM raw.geolocation;

-- Quick sanity check: date range of orders (expected: roughly Sep 2016 -> Oct 2018)
SELECT MIN(order_purchase_timestamp) AS first_order,
       MAX(order_purchase_timestamp) AS last_order
FROM raw.orders;
