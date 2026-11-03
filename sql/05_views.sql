-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 05: VIEWS AND MATERIALIZED VIEWS
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- ============================================================================
-- 1. STANDARD RELATIONAL VIEWS
-- ============================================================================

-- View 1.1: Comprehensive Product Catalog
CREATE OR REPLACE VIEW v_product_catalog AS
SELECT 
    p.product_id,
    p.sku AS product_sku,
    p.name AS product_name,
    p.slug AS product_slug,
    p.status AS product_status,
    p.base_price,
    p.is_featured,
    p.average_rating,
    p.rating_count,
    b.name AS brand_name,
    b.slug AS brand_slug,
    c.name AS category_name,
    c.slug AS category_slug,
    parent_c.name AS parent_category_name,
    pi.image_url AS primary_image_url,
    COUNT(DISTINCT pv.variant_id) AS variant_count,
    MIN(pv.price) AS min_variant_price,
    MAX(pv.price) AS max_variant_price,
    COALESCE(SUM(i.quantity_on_hand - i.quantity_reserved), 0) AS total_available_stock
FROM products p
LEFT JOIN brands b ON p.brand_id = b.brand_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN categories parent_c ON c.parent_id = parent_c.category_id
LEFT JOIN product_images pi ON p.product_id = pi.product_id AND pi.is_primary = TRUE
LEFT JOIN product_variants pv ON p.product_id = pv.product_id AND pv.is_active = TRUE
LEFT JOIN inventory i ON pv.variant_id = i.product_variant_id
GROUP BY 
    p.product_id, p.sku, p.name, p.slug, p.status, p.base_price, 
    p.is_featured, p.average_rating, p.rating_count, b.name, b.slug, 
    c.name, c.slug, parent_c.name, pi.image_url;

-- View 1.2: Customer Order & Value Summary
CREATE OR REPLACE VIEW v_customer_order_summary AS
SELECT 
    c.customer_id,
    c.email,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.phone,
    c.status AS customer_status,
    c.created_at AS registered_at,
    COALESCE(cp.loyalty_points, 0) AS loyalty_points,
    COUNT(o.order_id) AS total_orders,
    COUNT(o.order_id) FILTER (WHERE o.order_status = 'DELIVERED') AS delivered_orders,
    COUNT(o.order_id) FILTER (WHERE o.order_status = 'CANCELLED') AS cancelled_orders,
    COALESCE(SUM(o.total_amount) FILTER (WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')), 0.00) AS total_lifetime_spend,
    COALESCE(ROUND(AVG(o.total_amount) FILTER (WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')), 2), 0.00) AS avg_order_value,
    MAX(o.placed_at) AS last_order_date,
    ca.city AS default_shipping_city,
    ca.state_province AS default_shipping_state
FROM customers c
LEFT JOIN customer_profiles cp ON c.customer_id = cp.customer_id
LEFT JOIN customer_addresses ca ON c.customer_id = ca.customer_id AND ca.is_default = TRUE AND ca.address_type IN ('SHIPPING', 'BOTH')
LEFT JOIN orders o ON c.customer_id = o.customer_id
GROUP BY 
    c.customer_id, c.email, c.first_name, c.last_name, c.phone, 
    c.status, c.created_at, cp.loyalty_points, ca.city, ca.state_province;

-- View 1.3: Real-Time Low Stock & Replenishment Alert View
CREATE OR REPLACE VIEW v_low_stock_alerts AS
SELECT 
    i.inventory_id,
    w.warehouse_code,
    w.name AS warehouse_name,
    w.contact_person,
    w.email AS warehouse_contact_email,
    p.product_id,
    p.name AS product_name,
    pv.variant_id,
    pv.sku AS variant_sku,
    pv.variant_name,
    i.quantity_on_hand,
    i.quantity_reserved,
    (i.quantity_on_hand - i.quantity_reserved) AS available_quantity,
    i.reorder_point,
    i.reorder_quantity,
    (i.reorder_point - (i.quantity_on_hand - i.quantity_reserved)) AS stock_deficit,
    s.company_name AS preferred_supplier,
    sp.purchase_price AS estimated_unit_cost,
    ((i.reorder_point - (i.quantity_on_hand - i.quantity_reserved)) * sp.purchase_price) AS estimated_reorder_cost
FROM inventory i
JOIN warehouses w ON i.warehouse_id = w.warehouse_id
JOIN product_variants pv ON i.product_variant_id = pv.variant_id
JOIN products p ON pv.product_id = p.product_id
LEFT JOIN supplier_products sp ON p.product_id = sp.product_id
LEFT JOIN suppliers s ON sp.supplier_id = s.supplier_id
WHERE (i.quantity_on_hand - i.quantity_reserved) <= i.reorder_point
ORDER BY stock_deficit DESC;

-- View 1.4: Pending Orders Fulfillment Dashboard
CREATE OR REPLACE VIEW v_pending_orders_fulfillment AS
SELECT 
    o.order_id,
    o.order_number,
    o.placed_at,
    o.order_status,
    c.customer_id,
    c.first_name || ' ' || c.last_name AS customer_name,
    c.email AS customer_email,
    o.shipping_address_snapshot->>'city' AS destination_city,
    o.shipping_address_snapshot->>'state_province' AS destination_state,
    o.shipping_address_snapshot->>'postal_code' AS destination_postal_code,
    sd.carrier_name,
    sd.shipping_method,
    sd.shipping_status,
    COUNT(oi.order_item_id) AS total_unique_items,
    SUM(oi.quantity) AS total_units_to_pack,
    o.total_amount
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN shipping_details sd ON o.order_id = sd.order_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status IN ('PENDING', 'CONFIRMED', 'PROCESSING')
GROUP BY 
    o.order_id, o.order_number, o.placed_at, o.order_status,
    c.customer_id, c.first_name, c.last_name, c.email,
    o.shipping_address_snapshot, sd.carrier_name, sd.shipping_method, sd.shipping_status;

-- View 1.5: Payment Settlement & Reconciliation
CREATE OR REPLACE VIEW v_payment_settlement_reconciliation AS
SELECT 
    p.payment_id,
    p.transaction_reference,
    p.gateway_provider,
    p.payment_method,
    p.payment_status,
    p.amount AS payment_amount,
    p.created_at AS payment_date,
    o.order_id,
    o.order_number,
    o.order_status,
    o.total_amount AS order_total_amount,
    (p.amount - o.total_amount) AS reconciliation_variance,
    CASE 
        WHEN p.amount = o.total_amount AND p.payment_status = 'CAPTURED' THEN 'MATCHED'
        WHEN p.payment_status = 'REFUNDED' THEN 'REFUNDED'
        WHEN p.amount <> o.total_amount THEN 'AMOUNT_MISMATCH'
        ELSE 'PENDING_SETTLEMENT'
    END AS reconciliation_status
FROM payments p
JOIN orders o ON p.order_id = o.order_id;

-- ============================================================================
-- 2. MATERIALIZED VIEWS FOR ANALYTICS AND EXECUTIVE REPORTING
-- ============================================================================

-- Materialized View 2.1: Monthly Revenue & Financial Reporting
DROP MATERIALIZED VIEW IF EXISTS mv_monthly_sales_revenue CASCADE;
CREATE MATERIALIZED VIEW mv_monthly_sales_revenue AS
SELECT 
    TO_CHAR(o.placed_at, 'YYYY-MM') AS sales_month,
    EXTRACT(YEAR FROM o.placed_at)::INT AS report_year,
    EXTRACT(MONTH FROM o.placed_at)::INT AS report_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    COUNT(DISTINCT o.customer_id) AS unique_purchasing_customers,
    SUM(o.subtotal_amount) AS gross_subtotal,
    SUM(o.discount_amount) AS total_discounts_granted,
    SUM(o.tax_amount) AS total_tax_collected,
    SUM(o.shipping_fee) AS total_shipping_revenue,
    SUM(o.total_amount) AS net_revenue,
    ROUND(AVG(o.total_amount), 2) AS average_order_value,
    SUM(CASE WHEN o.order_status = 'CANCELLED' THEN 1 ELSE 0 END) AS cancelled_orders_count,
    COALESCE(SUM(CASE WHEN o.order_status = 'CANCELLED' THEN o.total_amount ELSE 0 END), 0.00) AS lost_revenue_cancelled
FROM orders o
WHERE o.order_status <> 'CANCELLED'
GROUP BY TO_CHAR(o.placed_at, 'YYYY-MM'), EXTRACT(YEAR FROM o.placed_at), EXTRACT(MONTH FROM o.placed_at)
WITH DATA;

-- Unique Index required for CONCURRENT refresh of Materialized View
CREATE UNIQUE INDEX IF NOT EXISTS unq_mv_monthly_sales_month ON mv_monthly_sales_revenue(sales_month);

-- Materialized View 2.2: Best-Selling Products Leaderboard
DROP MATERIALIZED VIEW IF EXISTS mv_best_selling_products CASCADE;
CREATE MATERIALIZED VIEW mv_best_selling_products AS
SELECT 
    p.product_id,
    p.sku,
    p.name AS product_name,
    c.name AS category_name,
    b.name AS brand_name,
    p.average_rating,
    p.rating_count,
    COUNT(DISTINCT oi.order_id) AS times_ordered,
    SUM(oi.quantity) AS total_units_sold,
    SUM(oi.line_total) AS total_gross_sales,
    ROUND(AVG(oi.unit_price), 2) AS average_selling_price
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN brands b ON p.brand_id = b.brand_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')
GROUP BY p.product_id, p.sku, p.name, c.name, b.name, p.average_rating, p.rating_count
WITH DATA;

-- Unique index required for CONCURRENT refresh
CREATE UNIQUE INDEX IF NOT EXISTS unq_mv_best_selling_product_id ON mv_best_selling_products(product_id);

-- ============================================================================
-- 3. STORED PROCEDURE TO REFRESH MATERIALIZED VIEWS
-- ============================================================================

CREATE OR REPLACE PROCEDURE sp_refresh_sales_reports()
LANGUAGE plpgsql
AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_monthly_sales_revenue;
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_best_selling_products;
    
    INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, new_values)
    VALUES ('materialized_views', 'mv_monthly_sales_revenue,mv_best_selling_products', 
            'UPDATE', 'CRON_REPORTER', 
            jsonb_build_object('refreshed_at', CURRENT_TIMESTAMP, 'status', 'SUCCESS'));
END;
$$;
