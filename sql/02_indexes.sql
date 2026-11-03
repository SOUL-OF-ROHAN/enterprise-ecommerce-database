-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 02: PERFORMANCE INDEXES (B-Tree, GIN, Composite, Partial)
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- ----------------------------------------------------------------------------
-- MODULE 1: CUSTOMER MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_customers_status ON customers(status);
CREATE INDEX IF NOT EXISTS idx_customers_created_at ON customers(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_customer_addresses_cust_id ON customer_addresses(customer_id);

-- Partial index: Quickly find the single default address per customer
CREATE INDEX IF NOT EXISTS idx_cust_addresses_default 
ON customer_addresses(customer_id) 
WHERE is_default = TRUE;

-- GIN index for JSONB customer preferences (marketing & personalized feeds)
CREATE INDEX IF NOT EXISTS idx_customer_profiles_preferences_gin 
ON customer_profiles USING GIN (preferences);

-- ----------------------------------------------------------------------------
-- MODULE 2: PRODUCT MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_categories_parent_id ON categories(parent_id);
CREATE INDEX IF NOT EXISTS idx_categories_is_active ON categories(is_active);

CREATE INDEX IF NOT EXISTS idx_products_brand_id ON products(brand_id);
CREATE INDEX IF NOT EXISTS idx_products_category_id ON products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_status ON products(status);
CREATE INDEX IF NOT EXISTS idx_products_featured ON products(is_featured) WHERE is_featured = TRUE;

-- Composite index for category browsing and price sorting/filtering
CREATE INDEX IF NOT EXISTS idx_products_cat_status_price 
ON products(category_id, status, base_price);

-- Full-Text Search (GIN) index for high-performance product title & description search
CREATE INDEX IF NOT EXISTS idx_products_fts_gin 
ON products USING GIN (to_tsvector('english', name || ' ' || COALESCE(description, '')));

CREATE INDEX IF NOT EXISTS idx_product_variants_product_id ON product_variants(product_id);
CREATE INDEX IF NOT EXISTS idx_product_variants_is_active ON product_variants(is_active);

-- GIN index for JSONB variant attributes (e.g. querying size, color, storage)
CREATE INDEX IF NOT EXISTS idx_product_variants_attrs_gin 
ON product_variants USING GIN (attributes);

CREATE INDEX IF NOT EXISTS idx_product_images_prod_id ON product_images(product_id);
CREATE INDEX IF NOT EXISTS idx_product_images_primary ON product_images(product_id, is_primary) WHERE is_primary = TRUE;

-- ----------------------------------------------------------------------------
-- MODULE 3: INVENTORY MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_inventory_variant_id ON inventory(product_variant_id);
CREATE INDEX IF NOT EXISTS idx_inventory_warehouse_id ON inventory(warehouse_id);

-- Partial index for low-stock alerting
CREATE INDEX IF NOT EXISTS idx_inventory_low_stock 
ON inventory(warehouse_id, product_variant_id) 
WHERE quantity_on_hand <= reorder_point;

-- Composite index for stock transaction historical audits
CREATE INDEX IF NOT EXISTS idx_stock_txn_variant_date 
ON stock_transactions(product_variant_id, created_at DESC);

CREATE INDEX IF NOT EXISTS idx_stock_txn_ref 
ON stock_transactions(reference_type, reference_id);

CREATE INDEX IF NOT EXISTS idx_stock_adj_inv_id ON stock_adjustments(inventory_id);

-- ----------------------------------------------------------------------------
-- MODULE 4: SHOPPING CART MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_shopping_carts_customer_id ON shopping_carts(customer_id);

-- Partial index for fast active cart lookup
CREATE INDEX IF NOT EXISTS idx_shopping_carts_active 
ON shopping_carts(customer_id) 
WHERE status = 'ACTIVE';

CREATE INDEX IF NOT EXISTS idx_cart_items_cart_id ON cart_items(cart_id);
CREATE INDEX IF NOT EXISTS idx_cart_items_variant_id ON cart_items(product_variant_id);

-- ----------------------------------------------------------------------------
-- MODULE 5: ORDER MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_orders_customer_id ON orders(customer_id);
CREATE INDEX IF NOT EXISTS idx_orders_order_status ON orders(order_status);
CREATE INDEX IF NOT EXISTS idx_orders_placed_at ON orders(placed_at DESC);

-- Composite index: Customer order history ordered chronologically
CREATE INDEX IF NOT EXISTS idx_orders_cust_placed_at 
ON orders(customer_id, placed_at DESC);

-- Composite index: Operations dashboard for pending fulfillment
CREATE INDEX IF NOT EXISTS idx_orders_status_placed 
ON orders(order_status, placed_at ASC) 
WHERE order_status IN ('CONFIRMED', 'PROCESSING');

CREATE INDEX IF NOT EXISTS idx_order_items_order_id ON order_items(order_id);
CREATE INDEX IF NOT EXISTS idx_order_items_variant_id ON order_items(product_variant_id);
CREATE INDEX IF NOT EXISTS idx_order_items_product_id ON order_items(product_id);

CREATE INDEX IF NOT EXISTS idx_order_status_history_order_id ON order_status_history(order_id);
CREATE INDEX IF NOT EXISTS idx_shipping_details_tracking ON shipping_details(tracking_number);
CREATE INDEX IF NOT EXISTS idx_shipping_details_status ON shipping_details(shipping_status);

-- ----------------------------------------------------------------------------
-- MODULE 6: PAYMENT MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_payments_order_id ON payments(order_id);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(payment_status);
CREATE INDEX IF NOT EXISTS idx_payments_created_at ON payments(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_payment_transactions_payment_id ON payment_transactions(payment_id);
CREATE INDEX IF NOT EXISTS idx_refunds_payment_id ON refunds(payment_id);
CREATE INDEX IF NOT EXISTS idx_refunds_order_id ON refunds(order_id);

-- ----------------------------------------------------------------------------
-- MODULE 7: DISCOUNT AND COUPON MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_coupons_active_window 
ON coupons(code, is_active, start_date, end_date);

CREATE INDEX IF NOT EXISTS idx_coupon_usage_coupon_id ON coupon_usage(coupon_id);
CREATE INDEX IF NOT EXISTS idx_coupon_usage_customer_id ON coupon_usage(customer_id);
CREATE INDEX IF NOT EXISTS idx_discounts_active_dates ON discounts(is_active, start_date, end_date);

-- ----------------------------------------------------------------------------
-- MODULE 8: PRODUCT REVIEW MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_reviews_product_id ON reviews(product_id);
CREATE INDEX IF NOT EXISTS idx_reviews_customer_id ON reviews(customer_id);
CREATE INDEX IF NOT EXISTS idx_reviews_rating ON reviews(product_id, rating DESC);

-- ----------------------------------------------------------------------------
-- MODULE 9: WISHLIST MANAGEMENT INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_wishlists_customer_id ON wishlists(customer_id);
CREATE INDEX IF NOT EXISTS idx_wishlist_items_wishlist_id ON wishlist_items(wishlist_id);
CREATE INDEX IF NOT EXISTS idx_wishlist_items_product_id ON wishlist_items(product_id);

-- ----------------------------------------------------------------------------
-- MODULE 10: ADMINISTRATION AND AUDITING INDEXES
-- ----------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_audit_logs_entity ON audit_logs(entity_name, entity_id);
CREATE INDEX IF NOT EXISTS idx_audit_logs_timestamp ON audit_logs(timestamp DESC);
CREATE INDEX IF NOT EXISTS idx_audit_logs_action ON audit_logs(action_type);

-- GIN index for JSONB audit logs (searching changed columns or IDs)
CREATE INDEX IF NOT EXISTS idx_audit_logs_new_vals_gin 
ON audit_logs USING GIN (new_values);
