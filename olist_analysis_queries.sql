/*
===============================================================================
Olist Brazilian E-Commerce Analysis
Tool: Microsoft SQL Server (T-SQL) via SSMS
Dataset: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
===============================================================================
*/

-- ==========================================================================
-- SETUP: Database creation and initial schema check
-- ==========================================================================

CREATE DATABASE OlistEcommerce;
GO

USE OlistEcommerce;
GO

-- Confirm table and column structure after importing CSVs via SSMS Import Flat File wizard
SELECT TABLE_NAME, COLUMN_NAME, DATA_TYPE
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME IN (
    'olist_customers_dataset',
    'olist_order_items_dataset',
    'olist_order_payments_dataset',
    'olist_order_reviews_dataset',
    'olist_orders_dataset',
    'olist_products_dataset',
    'olist_sellers_dataset',
    'product_category_name_translation'
)
ORDER BY TABLE_NAME, ORDINAL_POSITION;

-- Fix: category translation table imported with generic column names (column1/column2)
-- Renamed to meaningful names for use in joins
EXEC sp_rename 'dbo.product_category_name_translation.column1', 'product_category_name', 'COLUMN';
EXEC sp_rename 'dbo.product_category_name_translation.column2', 'product_category_name_english', 'COLUMN';

-- Verify rename worked and data is in the right order (Portuguese -> English)
SELECT COLUMN_NAME
FROM INFORMATION_SCHEMA.COLUMNS
WHERE TABLE_NAME = 'product_category_name_translation';

SELECT TOP 5 * FROM product_category_name_translation;


-- ==========================================================================
-- QUERY 1: Monthly Revenue Trend
-- Business question: How has revenue grown over time?
-- Insight: Revenue grew steadily from late 2016, peaked ~Nov 2017 (~R$1.0M),
--          likely driven by Black Friday seasonality.
-- ==========================================================================

SELECT
    FORMAT(o.order_purchase_timestamp, 'yyyy-MM') AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.price) AS total_revenue
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY FORMAT(o.order_purchase_timestamp, 'yyyy-MM')
ORDER BY order_month;


-- ==========================================================================
-- QUERY 2: Top Categories by Revenue + Cancellation Rate
-- Business question: Which categories drive revenue, and which are riskiest?
-- Insight: Health & beauty and watches/gifts lead in revenue. Musical
--          instruments show a cancellation rate ~4x higher than top categories.
-- ==========================================================================

SELECT
    t.product_category_name_english AS category,
    COUNT(DISTINCT o.order_id) AS total_orders,
    SUM(oi.price) AS total_revenue,
    SUM(CASE WHEN o.order_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_orders,
    CAST(SUM(CASE WHEN o.order_status = 'canceled' THEN 1 ELSE 0 END) AS FLOAT)
        / COUNT(DISTINCT o.order_id) * 100 AS cancellation_rate_pct
FROM olist_orders_dataset o
JOIN olist_order_items_dataset oi ON o.order_id = oi.order_id
JOIN olist_products_dataset p ON oi.product_id = p.product_id
LEFT JOIN product_category_name_translation t ON p.product_category_name = t.product_category_name
GROUP BY t.product_category_name_english
ORDER BY total_revenue DESC;


-- ==========================================================================
-- QUERY 3: Delivery Delay by State + Review Score Correlation
-- Business question: Do delivery delays explain regional review score gaps?
-- Insight: Review scores vary meaningfully by state even when delivery timing
--          is similar, suggesting regional factors beyond logistics matter.
-- ==========================================================================

SELECT
    c.customer_state,
    AVG(DATEDIFF(DAY, o.order_delivered_customer_date, o.order_estimated_delivery_date)) AS avg_days_early_or_late,
    AVG(CAST(r.review_score AS FLOAT)) AS avg_review_score,
    COUNT(DISTINCT o.order_id) AS total_orders
FROM olist_orders_dataset o
JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
JOIN olist_order_reviews_dataset r ON o.order_id = r.order_id
WHERE o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY avg_review_score ASC;


-- ==========================================================================
-- QUERY 4a: Repeat Customer Rate
-- Business question: What percentage of customers come back for a 2nd order?
-- Insight: Only 3.04% of customers place a second order — a major retention gap.
-- ==========================================================================

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        o.order_id,
        o.order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_rank
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
)
SELECT
    COUNT(DISTINCT customer_unique_id) AS total_customers,
    SUM(CASE WHEN order_rank = 2 THEN 1 ELSE 0 END) AS repeat_customers,
    CAST(SUM(CASE WHEN order_rank = 2 THEN 1 ELSE 0 END) AS FLOAT)
        / COUNT(DISTINCT customer_unique_id) * 100 AS repeat_rate_pct
FROM customer_orders;


-- ==========================================================================
-- QUERY 4b: Average Time Between First and Second Order
-- Business question: How long until a repeat customer orders again?
-- Insight: Repeat customers take ~80 days on average for their 2nd order —
--          suggesting a 60-90 day window is critical for re-engagement.
-- ==========================================================================

WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        o.order_purchase_timestamp,
        ROW_NUMBER() OVER (PARTITION BY c.customer_unique_id ORDER BY o.order_purchase_timestamp) AS order_rank
    FROM olist_orders_dataset o
    JOIN olist_customers_dataset c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),
first_orders AS (
    SELECT customer_unique_id, order_purchase_timestamp AS first_order_date
    FROM customer_orders WHERE order_rank = 1
),
second_orders AS (
    SELECT customer_unique_id, order_purchase_timestamp AS second_order_date
    FROM customer_orders WHERE order_rank = 2
)
SELECT AVG(DATEDIFF(DAY, f.first_order_date, s.second_order_date)) AS avg_days_between_orders
FROM first_orders f
JOIN second_orders s ON f.customer_unique_id = s.customer_unique_id;


-- ==========================================================================
-- QUERY 5: Seller Performance (Revenue vs Review Score)
-- Business question: Do top-revenue sellers sacrifice customer satisfaction?
-- Insight: Top sellers by revenue also maintain strong review scores (4.0+),
--          showing scale and quality aren't mutually exclusive here.
-- ==========================================================================

SELECT
    s.seller_id,
    s.seller_state,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    SUM(oi.price) AS total_revenue,
    AVG(CAST(r.review_score AS FLOAT)) AS avg_review_score
FROM olist_sellers_dataset s
JOIN olist_order_items_dataset oi ON s.seller_id = oi.seller_id
JOIN olist_order_reviews_dataset r ON oi.order_id = r.order_id
GROUP BY s.seller_id, s.seller_state
HAVING COUNT(DISTINCT oi.order_id) >= 10  -- filter out low-volume sellers for a fairer comparison
ORDER BY total_revenue DESC;


-- ==========================================================================
-- QUERY 6: Payment Method vs Order Value / Cancellation Rate
-- Business question: Does payment method affect order value or cancellations?
-- Insight: Credit card dominates (~74% of orders, avg 3.5 installments).
--          Vouchers show a notably higher cancellation rate (~2.97% vs ~0.5%
--          for other methods) — a possible checkout friction or fraud signal.
-- ==========================================================================

SELECT
    p.payment_type,
    COUNT(DISTINCT o.order_id) AS total_orders,
    AVG(p.payment_value) AS avg_order_value,
    AVG(CAST(p.payment_installments AS FLOAT)) AS avg_installments,
    SUM(CASE WHEN o.order_status = 'canceled' THEN 1 ELSE 0 END) AS canceled_orders,
    CAST(SUM(CASE WHEN o.order_status = 'canceled' THEN 1 ELSE 0 END) AS FLOAT)
        / COUNT(DISTINCT o.order_id) * 100 AS cancellation_rate_pct
FROM olist_order_payments_dataset p
JOIN olist_orders_dataset o ON p.order_id = o.order_id
GROUP BY p.payment_type
ORDER BY total_orders DESC;
