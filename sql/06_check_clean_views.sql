-- =====================================================================
-- 06_check_clean_views.sql
-- Purpose : Reconcile the clean views with numbers already verified.
-- Expected: every "diff" column = 0.
-- =====================================================================

-- 1) Grain check: one row per order in fact_orders
SELECT COUNT(*) AS n_rows, COUNT(DISTINCT order_id) AS n_orders,
       COUNT(*) - COUNT(DISTINCT order_id) AS diff_duplicates      -- expected 0
FROM clean.fact_orders;

-- 2) Revenue reconciles across both views and with the verified total (13,221,498.11)
SELECT (SELECT SUM(order_value) FROM clean.fact_orders)      AS revenue_orders_view,
       (SELECT SUM(price)       FROM clean.fact_order_items) AS revenue_items_view,
       (SELECT SUM(order_value) FROM clean.fact_orders) - 13221498.11 AS diff_vs_verified;  -- expected 0

-- 3) Late orders among reviewed orders (verified: 6,381 late / 89,443 on time)
SELECT SUM(is_late) AS n_late,
       COUNT(*) - SUM(is_late) AS n_on_time
FROM clean.fact_orders
WHERE review_score IS NOT NULL
  AND is_late IS NOT NULL;

-- 4) Number of delivered orders (verified: 96,478) and AOV (verified: 137.04)
SELECT COUNT(*) AS n_orders,
       ROUND(SUM(order_value) / COUNT(*), 2) AS aov
FROM clean.fact_orders;
