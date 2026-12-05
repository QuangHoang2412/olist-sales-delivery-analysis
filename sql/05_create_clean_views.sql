-- =====================================================================
-- 05_create_clean_views.sql
-- Purpose : Business-ready views for Power BI. All KPI definitions live here,
--           so every dashboard number uses the same rules.
-- Rules   : - Only delivered orders (order_status = 'delivered')
--           - Revenue = item price, excluding freight (BRL)
--           - Late = delivered AFTER the estimated delivery date (compared by date)
-- Run in  : DBeaver, database olist  ->  Alt + X
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS clean;

-- ---------------------------------------------------------------------
-- View 1: clean.fact_orders  (1 row = 1 delivered order)
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW clean.fact_orders AS
WITH items AS (                       -- order value from items (1 row per order)
    SELECT order_id,
           COUNT(*)           AS n_items,
           SUM(price)         AS order_value,
           SUM(freight_value) AS freight_value
    FROM raw.order_items
    GROUP BY order_id
),
reviews AS (                          -- average review per order (1 row per order)
    SELECT order_id,
           AVG(review_score) AS review_score
    FROM raw.order_reviews
    GROUP BY order_id
)
SELECT o.order_id,
       c.customer_unique_id,
       c.customer_state,
       o.order_purchase_timestamp::date                                  AS purchase_date,
       DATE_TRUNC('month', o.order_purchase_timestamp)::date             AS purchase_month,
       o.order_delivered_customer_date::date                             AS delivered_date,
       o.order_estimated_delivery_date::date                             AS estimated_date,
       i.n_items,
       i.order_value,
       i.freight_value,
       CASE WHEN i.order_value > 200 THEN 'High'
            WHEN i.order_value >= 50 THEN 'Medium'
            ELSE 'Low'
       END                                                               AS value_band,
       o.order_delivered_customer_date::date
         - o.order_estimated_delivery_date::date                         AS days_late,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date THEN 1
            ELSE 0
       END                                                               AS is_late,
       CASE WHEN o.order_delivered_customer_date IS NULL THEN 'Unknown'
            WHEN o.order_delivered_customer_date::date <= o.order_estimated_delivery_date::date THEN 'On time'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= 3  THEN '1-3 days late'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= 7  THEN '4-7 days late'
            WHEN o.order_delivered_customer_date::date - o.order_estimated_delivery_date::date <= 14 THEN '8-14 days late'
            ELSE '15+ days late'
       END                                                               AS delay_bucket,
       ROUND(r.review_score, 2)                                          AS review_score,
       CASE WHEN r.review_score IS NULL THEN NULL
            WHEN r.review_score <= 2 THEN 1
            ELSE 0
       END                                                               AS is_negative_review
FROM raw.orders o
JOIN raw.customers c   ON c.customer_id = o.customer_id
JOIN items i           ON i.order_id = o.order_id        -- drops the few delivered orders with no items
LEFT JOIN reviews r    ON r.order_id = o.order_id        -- keep orders without reviews
WHERE o.order_status = 'delivered';

-- ---------------------------------------------------------------------
-- View 2: clean.fact_order_items  (1 row = 1 product line in a delivered order)
-- Used for category and seller analysis.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW clean.fact_order_items AS
SELECT oi.order_id,
       oi.order_item_id,
       oi.product_id,
       oi.seller_id,
       s.seller_state,
       COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
       oi.price,
       oi.freight_value
FROM raw.order_items oi
JOIN raw.orders o                     ON o.order_id = oi.order_id
LEFT JOIN raw.products p              ON p.product_id = oi.product_id
LEFT JOIN raw.category_translation ct ON ct.product_category_name = p.product_category_name
LEFT JOIN raw.sellers s               ON s.seller_id = oi.seller_id
WHERE o.order_status = 'delivered';
