-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 07: ENTERPRISE SQL QUERY COLLECTION & ANALYTICS WORKBOOK
-- Contains: CRUD Operations, Joins, Aggregations, CTEs, Window Functions,
--           Hierarchical Queries, Subqueries & Executive Reporting Queries
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- ============================================================================
-- SECTION 1: CORE CRUD OPERATIONS
-- ============================================================================

-- Query 1.1: Insert a new customer with profile in a single atomic transaction
BEGIN;
WITH new_cust AS (
    INSERT INTO customers (email, first_name, last_name, phone, status)
    VALUES ('elizabeth.bennet@example.com', 'Elizabeth', 'Bennet', '+1-202-555-0789', 'ACTIVE')
    RETURNING customer_id
)
INSERT INTO customer_profiles (customer_id, date_of_birth, gender, loyalty_points, preferences)
SELECT customer_id, '1998-07-16', 'Female', 50, '{"newsletter": true, "theme": "dark"}'::jsonb
FROM new_cust;
COMMIT;

-- Query 1.2: Update product prices with a 5% inflation adjustment across a category
UPDATE products
SET base_price = ROUND(base_price * 1.05, 2),
    updated_at = CURRENT_TIMESTAMP
WHERE category_id IN (
    SELECT category_id FROM categories WHERE slug = 'consumer-electronics'
) AND status = 'PUBLISHED';

-- Query 1.3: Soft delete an inactive or unverified customer
UPDATE customers
SET status = 'DELETED',
    updated_at = CURRENT_TIMESTAMP
WHERE email = 'elizabeth.bennet@example.com';

-- Query 1.4: Safe item removal from shopping cart
DELETE FROM cart_items
WHERE cart_id = '98000000-0000-0000-0000-000000000001'
  AND product_variant_id = '70000000-0000-0000-0000-000000000015';

-- ============================================================================
-- SECTION 2: ADVANCED JOINS (INNER, LEFT, FULL OUTER, CROSS & SELF JOIN)
-- ============================================================================

-- Query 2.1: Multi-Table INNER JOIN (Full Order Line Item Breakdown)
SELECT 
    o.order_number,
    o.placed_at,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email,
    oi.product_name,
    oi.variant_name,
    oi.sku,
    oi.unit_price,
    oi.quantity,
    oi.line_total,
    p.gateway_provider,
    p.payment_status
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN payments p ON o.order_id = p.order_id
WHERE o.order_status = 'DELIVERED'
ORDER BY o.placed_at DESC;

-- Query 2.2: LEFT OUTER JOIN (Find products with ZERO sales orders)
SELECT 
    p.product_id,
    p.sku,
    p.name AS product_name,
    p.base_price,
    c.name AS category_name
FROM products p
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE oi.order_item_id IS NULL;

-- Query 2.3: Recursive CTE / Self Join for Category Hierarchy Tree
WITH RECURSIVE CategoryTree AS (
    -- Anchor member: Top-level root categories
    SELECT 
        category_id,
        parent_id,
        name,
        slug,
        1 AS level,
        name::TEXT AS category_path
    FROM categories
    WHERE parent_id IS NULL

    UNION ALL

    -- Recursive member: Child subcategories
    SELECT 
        c.category_id,
        c.parent_id,
        c.name,
        c.slug,
        ct.level + 1 AS level,
        ct.category_path || ' -> ' || c.name AS category_path
    FROM categories c
    JOIN CategoryTree ct ON c.parent_id = ct.category_id
)
SELECT level, category_path, slug
FROM CategoryTree
ORDER BY category_path;

-- ============================================================================
-- SECTION 3: GROUP BY, HAVING & AGGREGATE FUNCTIONS
-- ============================================================================

-- Query 3.1: Category Performance with HAVING filter (categories generating > $1,000 revenue)
SELECT 
    c.name AS category_name,
    COUNT(DISTINCT p.product_id) AS total_products,
    COUNT(oi.order_item_id) AS total_units_sold,
    COALESCE(SUM(oi.line_total), 0.00) AS total_gross_revenue,
    ROUND(COALESCE(AVG(oi.unit_price), 0.00), 2) AS avg_selling_price
FROM categories c
JOIN products p ON c.category_id = p.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
GROUP BY c.category_id, c.name
HAVING COALESCE(SUM(oi.line_total), 0.00) >= 1000.00
ORDER BY total_gross_revenue DESC;

-- Query 3.2: Warehouse Stock Valuations and Utilization
SELECT 
    w.warehouse_code,
    w.name AS warehouse_name,
    COUNT(DISTINCT i.product_variant_id) AS unique_skus_stocked,
    SUM(i.quantity_on_hand) AS total_physical_units,
    SUM(i.quantity_reserved) AS total_allocated_units,
    SUM(i.quantity_on_hand - i.quantity_reserved) AS total_available_units,
    ROUND(SUM(i.quantity_on_hand * pv.price), 2) AS total_inventory_valuation_usd
FROM warehouses w
JOIN inventory i ON w.warehouse_id = i.warehouse_id
JOIN product_variants pv ON i.product_variant_id = pv.variant_id
GROUP BY w.warehouse_id, w.warehouse_code, w.name
ORDER BY total_inventory_valuation_usd DESC;

-- ============================================================================
-- SECTION 4: SUBQUERIES (CORRELATED, EXISTS, SCALAR & IN)
-- ============================================================================

-- Query 4.1: Correlated Subquery (Identify customers spending more than system average)
SELECT 
    c.customer_id,
    c.email,
    c.first_name || ' ' || c.last_name AS customer_name,
    (SELECT SUM(o.total_amount) 
     FROM orders o 
     WHERE o.customer_id = c.customer_id 
       AND o.order_status NOT IN ('CANCELLED', 'REFUNDED')) AS customer_total_spend
FROM customers c
WHERE (SELECT SUM(o.total_amount) 
       FROM orders o 
       WHERE o.customer_id = c.customer_id 
         AND o.order_status NOT IN ('CANCELLED', 'REFUNDED')) > (
    SELECT AVG(total_amount) 
    FROM orders 
    WHERE order_status NOT IN ('CANCELLED', 'REFUNDED')
)
ORDER BY customer_total_spend DESC;

-- Query 4.2: EXISTS (Find verified customers who submitted at least one 5-star review)
SELECT c.customer_id, c.email, c.first_name, c.last_name
FROM customers c
WHERE EXISTS (
    SELECT 1 
    FROM reviews r
    WHERE r.customer_id = c.customer_id 
      AND r.rating = 5 
      AND r.status = 'APPROVED'
);

-- ============================================================================
-- SECTION 5: WINDOW FUNCTIONS & ANALYTIC RANKINGS
-- ============================================================================

-- Query 5.1: Top 2 Highest Revenue Products per Category (DENSE_RANK & PARTITION BY)
WITH ProductSalesRank AS (
    SELECT 
        c.name AS category_name,
        p.name AS product_name,
        p.sku,
        COALESCE(SUM(oi.line_total), 0.00) AS total_sales,
        DENSE_RANK() OVER (
            PARTITION BY c.category_id 
            ORDER BY COALESCE(SUM(oi.line_total), 0.00) DESC
        ) AS sales_rank_in_category
    FROM categories c
    JOIN products p ON c.category_id = p.category_id
    LEFT JOIN order_items oi ON p.product_id = oi.product_id
    GROUP BY c.category_id, c.name, p.product_id, p.name, p.sku
)
SELECT category_name, sales_rank_in_category, product_name, sku, total_sales
FROM ProductSalesRank
WHERE sales_rank_in_category <= 2
ORDER BY category_name, sales_rank_in_category;

-- Query 5.2: Running Total and Moving Average of Daily Revenue (SUM OVER, AVG OVER)
SELECT 
    DATE(placed_at) AS order_date,
    COUNT(order_id) AS orders_count,
    SUM(total_amount) AS daily_revenue,
    SUM(SUM(total_amount)) OVER (
        ORDER BY DATE(placed_at) 
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS cumulative_running_revenue,
    ROUND(AVG(SUM(total_amount)) OVER (
        ORDER BY DATE(placed_at) 
        ROWS BETWEEN 6 PRECEDING AND CURRENT ROW
    ), 2) AS seven_day_moving_avg
FROM orders
WHERE order_status NOT IN ('CANCELLED', 'REFUNDED')
GROUP BY DATE(placed_at)
ORDER BY order_date;

-- ============================================================================
-- SECTION 6: RFM (RECENCY, FREQUENCY, MONETARY) CUSTOMER SEGMENTATION
-- ============================================================================

WITH RFM_Raw AS (
    SELECT 
        c.customer_id,
        c.first_name || ' ' || c.last_name AS customer_name,
        c.email,
        CURRENT_DATE - MAX(o.placed_at)::DATE AS recency_days,
        COUNT(o.order_id) AS frequency_orders,
        COALESCE(SUM(o.total_amount), 0.00) AS monetary_value
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email
),
RFM_Scores AS (
    SELECT 
        customer_id,
        customer_name,
        email,
        recency_days,
        frequency_orders,
        monetary_value,
        NTILE(4) OVER (ORDER BY recency_days ASC) AS r_score,
        NTILE(4) OVER (ORDER BY frequency_orders DESC) AS f_score,
        NTILE(4) OVER (ORDER BY monetary_value DESC) AS m_score
    FROM RFM_Raw
)
SELECT 
    customer_id,
    customer_name,
    email,
    recency_days,
    frequency_orders,
    monetary_value,
    (r_score + f_score + m_score) AS composite_rfm_score,
    CASE 
        WHEN (r_score + f_score + m_score) >= 10 THEN 'Champions (VIP)'
        WHEN (r_score + f_score + m_score) >= 7 THEN 'Loyal Potential'
        WHEN r_score >= 3 AND monetary_value > 200 THEN 'At Risk Big Spenders'
        ELSE 'Needs Attention'
    END AS customer_segment
FROM RFM_Scores
ORDER BY composite_rfm_score DESC, monetary_value DESC;

-- ============================================================================
-- SECTION 7: FULL-TEXT SEARCH & JSONB ATTRIBUTE QUERIES
-- ============================================================================

-- Query 7.1: PostgreSQL Full-Text Search with Relevance Scoring
SELECT 
    p.product_id,
    p.sku,
    p.name,
    p.base_price,
    ts_rank(to_tsvector('english', p.name || ' ' || COALESCE(p.description, '')), 
            to_tsquery('english', 'noise & cancellation | titanium | camera')) AS search_score
FROM products p
WHERE to_tsvector('english', p.name || ' ' || COALESCE(p.description, '')) @@ to_tsquery('english', 'noise & cancellation | titanium | camera')
ORDER BY search_score DESC;

-- Query 7.2: JSONB Containment & Extraction on Product Variant Attributes
SELECT 
    p.name AS product_name,
    pv.variant_name,
    pv.sku,
    pv.price,
    pv.attributes->>'color' AS color,
    pv.attributes->>'storage' AS storage_capacity,
    pv.attributes->>'size' AS apparel_size
FROM product_variants pv
JOIN products p ON pv.product_id = p.product_id
WHERE pv.attributes @> '{"color": "Midnight Black"}'::jsonb 
   OR pv.attributes ? 'storage';
