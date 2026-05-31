-- ============================================================================
-- Retail Sales Analysis -- Business Queries (Google BigQuery, Standard SQL)
-- Author: Wendell Williams Jr.
-- Dataset: retail_sales (tables: stores, customers, products, orders, order_items)
--
-- Revenue convention: a line item's revenue = quantity * unit_price * (1 - discount);
-- cost = quantity * unit_cost; profit = revenue - cost.
-- Only status = 'Completed' counts as a realized sale unless noted.
-- ============================================================================


-- ============================================================================
-- SECTION A -- Foundational aggregation & joins
-- ============================================================================

-- A1: Headline KPIs -- total revenue, orders, units, average order value.
SELECT
    COUNT(DISTINCT o.order_id)                                    AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),2) AS net_revenue,
    SUM(oi.quantity)                                              AS units_sold,
    ROUND(SAFE_DIVIDE(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),
                      COUNT(DISTINCT o.order_id)), 2)             AS avg_order_value
FROM `retail_sales.orders` o
JOIN `retail_sales.order_items` oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed';


-- A2: Revenue & profit by category, with margin %.
SELECT
    p.category,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)), 2)                AS net_revenue,
    ROUND(SUM(oi.quantity * (oi.unit_price * (1 - oi.discount) - p.unit_cost)),2) AS gross_profit,
    ROUND(100 * SAFE_DIVIDE(
        SUM(oi.quantity * (oi.unit_price * (1 - oi.discount) - p.unit_cost)),
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount))), 1)                 AS margin_pct
FROM `retail_sales.order_items` oi
JOIN `retail_sales.orders`   o ON o.order_id   = oi.order_id AND o.status = 'Completed'
JOIN `retail_sales.products` p ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY net_revenue DESC;


-- A3: Top 10 products by revenue.
SELECT
    p.product_name,
    p.category,
    SUM(oi.quantity)                                              AS units,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),2) AS net_revenue
FROM `retail_sales.order_items` oi
JOIN `retail_sales.orders`   o ON o.order_id   = oi.order_id AND o.status = 'Completed'
JOIN `retail_sales.products` p ON p.product_id = oi.product_id
GROUP BY p.product_name, p.category
ORDER BY net_revenue DESC
LIMIT 10;


-- ============================================================================
-- SECTION B -- Time-series & trend analysis
-- ============================================================================

-- B1: Monthly revenue trend.
SELECT
    FORMAT_DATE('%Y-%m', o.order_date)                           AS month,
    COUNT(DISTINCT o.order_id)                                   AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),2) AS net_revenue
FROM `retail_sales.orders` o
JOIN `retail_sales.order_items` oi ON oi.order_id = o.order_id
WHERE o.status = 'Completed'
GROUP BY month
ORDER BY month;


-- B2: Month-over-month growth (window function: LAG).
WITH monthly AS (
    SELECT
        FORMAT_DATE('%Y-%m', o.order_date) AS month,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM `retail_sales.orders` o
    JOIN `retail_sales.order_items` oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY month
)
SELECT
    month,
    ROUND(revenue, 2)                                AS revenue,
    ROUND(LAG(revenue) OVER (ORDER BY month), 2)     AS prev_month,
    ROUND(100 * SAFE_DIVIDE(revenue - LAG(revenue) OVER (ORDER BY month),
                            LAG(revenue) OVER (ORDER BY month)), 1) AS mom_growth_pct
FROM monthly
ORDER BY month;


-- B3: Year-to-date running total (windowed SUM with PARTITION).
WITH monthly AS (
    SELECT
        FORMAT_DATE('%Y',    o.order_date) AS yr,
        FORMAT_DATE('%Y-%m', o.order_date) AS month,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM `retail_sales.orders` o
    JOIN `retail_sales.order_items` oi ON oi.order_id = o.order_id
    WHERE o.status = 'Completed'
    GROUP BY yr, month
)
SELECT
    month,
    ROUND(revenue, 2)                                            AS revenue,
    ROUND(SUM(revenue) OVER (PARTITION BY yr ORDER BY month), 2) AS ytd_revenue
FROM monthly
ORDER BY month;


-- ============================================================================
-- SECTION C -- Customer analytics
-- ============================================================================

-- C1: Top 10 customers by lifetime spend.
SELECT
    c.customer_id,
    CONCAT(c.first_name, ' ', c.last_name)                       AS customer,
    c.segment,
    COUNT(DISTINCT o.order_id)                                   AS orders,
    ROUND(SUM(oi.quantity * oi.unit_price * (1 - oi.discount)),2) AS lifetime_value
FROM `retail_sales.customers` c
JOIN `retail_sales.orders` o       ON o.customer_id = c.customer_id AND o.status = 'Completed'
JOIN `retail_sales.order_items` oi ON oi.order_id   = o.order_id
GROUP BY c.customer_id, c.first_name, c.last_name, c.segment
ORDER BY lifetime_value DESC
LIMIT 10;


-- C2: New vs. returning orders per month (cohort logic).
-- Each customer's first completed order is "new"; later ones are "returning".
WITH first_order AS (
    SELECT customer_id, MIN(order_date) AS first_dt
    FROM `retail_sales.orders` WHERE status = 'Completed'
    GROUP BY customer_id
)
SELECT
    FORMAT_DATE('%Y-%m', o.order_date)                          AS month,
    SUM(CASE WHEN o.order_date = fo.first_dt THEN 1 ELSE 0 END) AS new_customers,
    SUM(CASE WHEN o.order_date > fo.first_dt THEN 1 ELSE 0 END) AS returning_orders
FROM `retail_sales.orders` o
JOIN first_order fo ON fo.customer_id = o.customer_id
WHERE o.status = 'Completed'
GROUP BY month
ORDER BY month;


-- C3: RFM customer segmentation (window function: NTILE).
-- Scores each customer 1-4 on Recency, Frequency, Monetary; labels the segment.
WITH cust AS (
    SELECT
        c.customer_id,
        MAX(o.order_date)                                    AS last_order,
        COUNT(DISTINCT o.order_id)                           AS frequency,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS monetary
    FROM `retail_sales.customers` c
    JOIN `retail_sales.orders` o       ON o.customer_id = c.customer_id AND o.status = 'Completed'
    JOIN `retail_sales.order_items` oi ON oi.order_id   = o.order_id
    GROUP BY c.customer_id
),
scored AS (
    SELECT
        customer_id,
        DATE_DIFF((SELECT MAX(order_date) FROM `retail_sales.orders`),
                  last_order, DAY)                  AS recency_days,
        frequency,
        ROUND(monetary, 2)                          AS monetary,
        NTILE(4) OVER (ORDER BY last_order)         AS r_score,   -- 4 = most recent
        NTILE(4) OVER (ORDER BY frequency)          AS f_score,
        NTILE(4) OVER (ORDER BY monetary)           AS m_score
    FROM cust
)
SELECT
    customer_id, recency_days, frequency, monetary,
    r_score, f_score, m_score,
    (r_score + f_score + m_score)                   AS rfm_total,
    CASE
        WHEN r_score = 4 AND f_score >= 3 THEN 'Champions'
        WHEN f_score >= 3                  THEN 'Loyal'
        WHEN r_score = 4                   THEN 'New / Active'
        WHEN r_score = 1                   THEN 'At Risk'
        ELSE 'Needs Attention'
    END                                             AS rfm_segment
FROM scored
ORDER BY rfm_total DESC
LIMIT 20;


-- ============================================================================
-- SECTION D -- Store / regional performance & ranking
-- ============================================================================

-- D1: Store rank within each region (window function: RANK with PARTITION).
WITH store_rev AS (
    SELECT
        s.region, s.store_name,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM `retail_sales.stores` s
    JOIN `retail_sales.orders` o       ON o.store_id  = s.store_id AND o.status = 'Completed'
    JOIN `retail_sales.order_items` oi ON oi.order_id = o.order_id
    GROUP BY s.region, s.store_name
)
SELECT
    region, store_name,
    ROUND(revenue, 2)                                      AS revenue,
    RANK() OVER (PARTITION BY region ORDER BY revenue DESC) AS rank_in_region
FROM store_rev
ORDER BY region, rank_in_region;


-- D2: Each category's share of its region's revenue (windowed SUM as denominator).
WITH cat_region AS (
    SELECT
        s.region, p.category,
        SUM(oi.quantity * oi.unit_price * (1 - oi.discount)) AS revenue
    FROM `retail_sales.stores` s
    JOIN `retail_sales.orders` o       ON o.store_id   = s.store_id AND o.status = 'Completed'
    JOIN `retail_sales.order_items` oi ON oi.order_id  = o.order_id
    JOIN `retail_sales.products` p     ON p.product_id = oi.product_id
    GROUP BY s.region, p.category
)
SELECT
    region, category,
    ROUND(revenue, 2)                                                            AS revenue,
    ROUND(100 * SAFE_DIVIDE(revenue, SUM(revenue) OVER (PARTITION BY region)), 1) AS pct_of_region
FROM cat_region
ORDER BY region, revenue DESC;


-- ============================================================================
-- SECTION E -- Operational metrics
-- ============================================================================

-- E1: Return & cancellation rate by category.
SELECT
    p.category,
    COUNT(DISTINCT o.order_id)                                         AS total_orders,
    COUNT(DISTINCT CASE WHEN o.status='Returned'  THEN o.order_id END) AS returned,
    COUNT(DISTINCT CASE WHEN o.status='Cancelled' THEN o.order_id END) AS cancelled,
    ROUND(100 * SAFE_DIVIDE(
        COUNT(DISTINCT CASE WHEN o.status='Returned' THEN o.order_id END),
        COUNT(DISTINCT o.order_id)), 1)                                AS return_rate_pct
FROM `retail_sales.orders` o
JOIN `retail_sales.order_items` oi ON oi.order_id  = o.order_id
JOIN `retail_sales.products` p     ON p.product_id = oi.product_id
GROUP BY p.category
ORDER BY return_rate_pct DESC;


-- E2: Does deeper discounting move more units?
SELECT
    CASE
        WHEN discount = 0      THEN '0% (full price)'
        WHEN discount <= 0.05  THEN '1-5%'
        WHEN discount <= 0.10  THEN '6-10%'
        WHEN discount <= 0.15  THEN '11-15%'
        ELSE '16%+'
    END                                                    AS discount_band,
    COUNT(*)                                               AS line_items,
    SUM(quantity)                                          AS units_sold,
    ROUND(AVG(quantity), 2)                                AS avg_units_per_line,
    ROUND(SUM(quantity * unit_price * (1 - discount)), 2)  AS net_revenue
FROM `retail_sales.order_items`
GROUP BY discount_band
ORDER BY discount_band;