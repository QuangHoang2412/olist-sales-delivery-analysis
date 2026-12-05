-- =====================================================================
-- 04_analysis_q1_q5.sql
-- Purpose : Analysis queries answering the five business questions.
-- Rules   : delivered orders only; revenue = item price (excl. freight, BRL);
--           late = delivered after the estimated date (compared by date).
-- Run in  : DBeaver / any PostgreSQL client, database olist.
-- =====================================================================


-- ---------------------------------------------------------------------
-- Q1. Revenue trend: monthly revenue, month-on-month growth, running total
-- ---------------------------------------------------------------------
WITH monthly AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           SUM(oi.price) AS revenue
    FROM raw.orders o
    JOIN raw.order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY 1
)
SELECT month,
       revenue,
       LAG(revenue) OVER (ORDER BY month) AS prev_revenue,
       ROUND(100.0 * (revenue - LAG(revenue) OVER (ORDER BY month))
             / NULLIF(LAG(revenue) OVER (ORDER BY month), 0), 1) AS mom_pct,
       SUM(revenue) OVER (ORDER BY month) AS running_revenue
FROM monthly
ORDER BY month;


-- ---------------------------------------------------------------------
-- Q2a. Top 10 categories by revenue (LEFT JOIN keeps uncategorised items)
-- ---------------------------------------------------------------------
SELECT COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
       SUM(oi.price) AS revenue
FROM raw.orders o
JOIN raw.order_items oi               ON oi.order_id = o.order_id
LEFT JOIN raw.products p              ON p.product_id = oi.product_id
LEFT JOIN raw.category_translation ct ON ct.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY 1
ORDER BY revenue DESC
LIMIT 10;

-- Q2b. Top 3 categories in each customer state
WITH state_category AS (
    SELECT c.customer_state AS state,
           COALESCE(ct.product_category_name_english, p.product_category_name, 'unknown') AS category,
           SUM(oi.price) AS revenue
    FROM raw.orders o
    JOIN raw.customers c                  ON c.customer_id = o.customer_id
    JOIN raw.order_items oi               ON oi.order_id = o.order_id
    LEFT JOIN raw.products p              ON p.product_id = oi.product_id
    LEFT JOIN raw.category_translation ct ON ct.product_category_name = p.product_category_name
    WHERE o.order_status = 'delivered'
    GROUP BY 1, 2
),
ranked AS (
    SELECT state, category, revenue,
           ROW_NUMBER() OVER (PARTITION BY state ORDER BY revenue DESC) AS rn
    FROM state_category
)
SELECT state, rn, category, revenue
FROM ranked
WHERE rn <= 3
ORDER BY state, rn;

-- Data quality: revenue lost if categories were joined with INNER JOIN
SELECT SUM(oi.price)                                                          AS total_all,
       SUM(oi.price) FILTER (WHERE ct.product_category_name IS NOT NULL)      AS total_with_translation,
       SUM(oi.price) FILTER (WHERE ct.product_category_name IS NULL)          AS total_lost
FROM raw.orders o
JOIN raw.order_items oi               ON oi.order_id = o.order_id
LEFT JOIN raw.products p              ON p.product_id = oi.product_id
LEFT JOIN raw.category_translation ct ON ct.product_category_name = p.product_category_name
WHERE o.order_status = 'delivered';


-- ---------------------------------------------------------------------
-- Q3. Revenue concentration by order value band
-- ---------------------------------------------------------------------
WITH order_totals AS (
    SELECT o.order_id, SUM(oi.price) AS order_value
    FROM raw.orders o
    JOIN raw.order_items oi ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY o.order_id
)
SELECT CASE WHEN order_value > 200 THEN 'High'
            WHEN order_value >= 50 THEN 'Medium'
            ELSE 'Low'
       END                                                                AS value_band,
       COUNT(*)                                                           AS n_orders,
       SUM(order_value)                                                   AS revenue,
       ROUND(100.0 * COUNT(*)         / SUM(COUNT(*))         OVER (), 1) AS pct_orders,
       ROUND(100.0 * SUM(order_value) / SUM(SUM(order_value)) OVER (), 1) AS pct_revenue
FROM order_totals
GROUP BY 1
ORDER BY revenue DESC;


-- ---------------------------------------------------------------------
-- Q4a. Late rate by customer state (states with 500+ orders)
-- ---------------------------------------------------------------------
WITH delivery AS (
    SELECT o.order_id,
           c.customer_state,
           CASE WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
                THEN 'Late' ELSE 'On time' END AS delivery_status
    FROM raw.orders o
    JOIN raw.customers c ON c.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT customer_state,
       COUNT(*)                                         AS n_orders,
       COUNT(*) FILTER (WHERE delivery_status = 'Late') AS n_late,
       ROUND(100.0 * COUNT(*) FILTER (WHERE delivery_status = 'Late') / COUNT(*), 1) AS late_rate_pct
FROM delivery
GROUP BY customer_state
HAVING COUNT(*) >= 500
ORDER BY late_rate_pct DESC;

-- Q4b. Late rate by purchase month (Jan 2017 – Aug 2018)
WITH delivery AS (
    SELECT DATE_TRUNC('month', o.order_purchase_timestamp)::date AS month,
           CASE WHEN o.order_delivered_customer_date::date > o.order_estimated_delivery_date::date
                THEN 'Late' ELSE 'On time' END AS delivery_status
    FROM raw.orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
      AND o.order_purchase_timestamp >= '2017-01-01'
)
SELECT month,
       COUNT(*)                                         AS n_orders,
       COUNT(*) FILTER (WHERE delivery_status = 'Late') AS n_late,
       ROUND(100.0 * COUNT(*) FILTER (WHERE delivery_status = 'Late') / COUNT(*), 1) AS late_rate_pct
FROM delivery
GROUP BY month
ORDER BY month;


-- ---------------------------------------------------------------------
-- Q5. Review score and share of 1–2 star reviews by delay length
--     (reviews are averaged per order first to avoid duplicate rows)
-- ---------------------------------------------------------------------
WITH delivery AS (
    SELECT order_id,
           order_delivered_customer_date::date - order_estimated_delivery_date::date AS days_late
    FROM raw.orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
),
review_per_order AS (
    SELECT order_id, AVG(review_score) AS review_score
    FROM raw.order_reviews
    GROUP BY order_id
),
bucketed AS (
    SELECT d.order_id, d.days_late, r.review_score,
           CASE WHEN d.days_late <= 0  THEN 'On time'
                WHEN d.days_late <= 3  THEN '1-3 days late'
                WHEN d.days_late <= 7  THEN '4-7 days late'
                WHEN d.days_late <= 14 THEN '8-14 days late'
                ELSE '15+ days late'
           END AS delay_bucket
    FROM delivery d
    JOIN review_per_order r ON r.order_id = d.order_id
)
SELECT delay_bucket,
       MIN(days_late)                                                     AS min_days,
       COUNT(*)                                                           AS n_orders,
       ROUND(AVG(review_score), 2)                                        AS avg_review,
       ROUND(100.0 * COUNT(*) FILTER (WHERE review_score <= 2) / COUNT(*), 1) AS negative_pct
FROM bucketed
GROUP BY delay_bucket
ORDER BY min_days;
