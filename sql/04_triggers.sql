-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 04: TRIGGERS AND AUTOMATION (PL/pgSQL)
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- ============================================================================
-- 1. AUTOMATIC TIMESTAMPTZ MAINTENANCE TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_auto_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$;

-- Apply updated_at trigger across all stateful entities
DROP TRIGGER IF EXISTS trg_customers_updated_at ON customers;
CREATE TRIGGER trg_customers_updated_at
BEFORE UPDATE ON customers
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_profiles_updated_at ON customer_profiles;
CREATE TRIGGER trg_customer_profiles_updated_at
BEFORE UPDATE ON customer_profiles
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_addresses_updated_at ON customer_addresses;
CREATE TRIGGER trg_customer_addresses_updated_at
BEFORE UPDATE ON customer_addresses
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_customer_authentications_updated_at ON customer_authentications;
CREATE TRIGGER trg_customer_authentications_updated_at
BEFORE UPDATE ON customer_authentications
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_categories_updated_at ON categories;
CREATE TRIGGER trg_categories_updated_at
BEFORE UPDATE ON categories
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_brands_updated_at ON brands;
CREATE TRIGGER trg_brands_updated_at
BEFORE UPDATE ON brands
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_products_updated_at ON products;
CREATE TRIGGER trg_products_updated_at
BEFORE UPDATE ON products
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_product_variants_updated_at ON product_variants;
CREATE TRIGGER trg_product_variants_updated_at
BEFORE UPDATE ON product_variants
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_warehouses_updated_at ON warehouses;
CREATE TRIGGER trg_warehouses_updated_at
BEFORE UPDATE ON warehouses
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_suppliers_updated_at ON suppliers;
CREATE TRIGGER trg_suppliers_updated_at
BEFORE UPDATE ON suppliers
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_inventory_updated_at ON inventory;
CREATE TRIGGER trg_inventory_updated_at
BEFORE UPDATE ON inventory
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_shopping_carts_updated_at ON shopping_carts;
CREATE TRIGGER trg_shopping_carts_updated_at
BEFORE UPDATE ON shopping_carts
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_cart_items_updated_at ON cart_items;
CREATE TRIGGER trg_cart_items_updated_at
BEFORE UPDATE ON cart_items
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_coupons_updated_at ON coupons;
CREATE TRIGGER trg_coupons_updated_at
BEFORE UPDATE ON coupons
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_orders_updated_at ON orders;
CREATE TRIGGER trg_orders_updated_at
BEFORE UPDATE ON orders
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_shipping_details_updated_at ON shipping_details;
CREATE TRIGGER trg_shipping_details_updated_at
BEFORE UPDATE ON shipping_details
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_payments_updated_at ON payments;
CREATE TRIGGER trg_payments_updated_at
BEFORE UPDATE ON payments
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_reviews_updated_at ON reviews;
CREATE TRIGGER trg_reviews_updated_at
BEFORE UPDATE ON reviews
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_review_responses_updated_at ON review_responses;
CREATE TRIGGER trg_review_responses_updated_at
BEFORE UPDATE ON review_responses
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_wishlists_updated_at ON wishlists;
CREATE TRIGGER trg_wishlists_updated_at
BEFORE UPDATE ON wishlists
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

DROP TRIGGER IF EXISTS trg_administrators_updated_at ON administrators;
CREATE TRIGGER trg_administrators_updated_at
BEFORE UPDATE ON administrators
FOR EACH ROW EXECUTE FUNCTION fn_auto_set_updated_at();

-- ============================================================================
-- 2. BUSINESS RULE: PREVENT NEGATIVE INVENTORY TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_prevent_negative_inventory()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF NEW.quantity_on_hand < 0 THEN
        RAISE EXCEPTION 'Negative inventory violation: quantity_on_hand (%) cannot be less than 0 for variant % in warehouse %',
            NEW.quantity_on_hand, NEW.product_variant_id, NEW.warehouse_id;
    END IF;

    IF NEW.quantity_reserved < 0 THEN
        RAISE EXCEPTION 'Negative reserved inventory violation: quantity_reserved (%) cannot be less than 0 for variant %',
            NEW.quantity_reserved, NEW.product_variant_id;
    END IF;

    IF NEW.quantity_reserved > NEW.quantity_on_hand THEN
        RAISE EXCEPTION 'Over-allocation violation: quantity_reserved (%) cannot exceed quantity_on_hand (%) for variant % in warehouse %',
            NEW.quantity_reserved, NEW.quantity_on_hand, NEW.product_variant_id, NEW.warehouse_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_check_negative_inventory ON inventory;
CREATE TRIGGER trg_check_negative_inventory
BEFORE INSERT OR UPDATE ON inventory
FOR EACH ROW EXECUTE FUNCTION fn_prevent_negative_inventory();

-- ============================================================================
-- 3. CART ITEM PRICE SNAPSHOT TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_snapshot_cart_item_price()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_variant_price NUMERIC(12,2);
BEGIN
    IF NEW.unit_price_snapshot IS NULL OR NEW.unit_price_snapshot <= 0 THEN
        SELECT price INTO v_variant_price
        FROM product_variants
        WHERE variant_id = NEW.product_variant_id;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Product variant % does not exist', NEW.product_variant_id;
        END IF;

        NEW.unit_price_snapshot := v_variant_price;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_cart_item_price_snapshot ON cart_items;
CREATE TRIGGER trg_cart_item_price_snapshot
BEFORE INSERT ON cart_items
FOR EACH ROW EXECUTE FUNCTION fn_snapshot_cart_item_price();

-- ============================================================================
-- 4. COUPON USAGE TRACKER TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_maintain_coupon_usage()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_max_uses INT;
    v_current_uses INT;
BEGIN
    SELECT max_uses_total, current_uses_count INTO v_max_uses, v_current_uses
    FROM coupons
    WHERE coupon_id = NEW.coupon_id
    FOR UPDATE;

    IF v_max_uses > 0 AND v_current_uses >= v_max_uses THEN
        RAISE EXCEPTION 'Coupon % has exceeded its total allowable usage limit of %',
            NEW.coupon_id, v_max_uses;
    END IF;

    UPDATE coupons
    SET current_uses_count = current_uses_count + 1,
        updated_at = CURRENT_TIMESTAMP
    WHERE coupon_id = NEW.coupon_id;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_coupon_usage_counter ON coupon_usage;
CREATE TRIGGER trg_coupon_usage_counter
AFTER INSERT ON coupon_usage
FOR EACH ROW EXECUTE FUNCTION fn_maintain_coupon_usage();

-- ============================================================================
-- 5. PRODUCT RATING & REVIEW RECALCULATION TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_sync_product_review_aggregates()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_target_product_id UUID;
    v_avg_rating NUMERIC(3,2);
    v_count INT;
BEGIN
    IF TG_OP = 'DELETE' THEN
        v_target_product_id := OLD.product_id;
    ELSE
        v_target_product_id := NEW.product_id;
    END IF;

    SELECT 
        COALESCE(ROUND(AVG(rating)::NUMERIC, 2), 0.00),
        COUNT(*)
    INTO v_avg_rating, v_count
    FROM reviews
    WHERE product_id = v_target_product_id
      AND status = 'APPROVED';

    UPDATE products
    SET average_rating = v_avg_rating,
        rating_count = v_count,
        updated_at = CURRENT_TIMESTAMP
    WHERE product_id = v_target_product_id;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_review_aggregates ON reviews;
CREATE TRIGGER trg_sync_review_aggregates
AFTER INSERT OR UPDATE OR DELETE ON reviews
FOR EACH ROW EXECUTE FUNCTION fn_sync_product_review_aggregates();

-- ============================================================================
-- 6. ORDER & PAYMENT AUDIT LOGGING TRIGGER
-- ============================================================================

CREATE OR REPLACE FUNCTION fn_audit_order_payment_events()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, new_values)
        VALUES (
            TG_TABLE_NAME, 
            COALESCE(NEW.order_id::TEXT, NEW.payment_id::TEXT, 'UNKNOWN'), 
            'INSERT', 
            COALESCE(current_setting('app.current_user', true), 'SYSTEM'), 
            to_jsonb(NEW)
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, old_values, new_values)
        VALUES (
            TG_TABLE_NAME, 
            COALESCE(NEW.order_id::TEXT, NEW.payment_id::TEXT, 'UNKNOWN'), 
            'UPDATE', 
            COALESCE(current_setting('app.current_user', true), 'SYSTEM'), 
            to_jsonb(OLD), 
            to_jsonb(NEW)
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, old_values)
        VALUES (
            TG_TABLE_NAME, 
            COALESCE(OLD.order_id::TEXT, OLD.payment_id::TEXT, 'UNKNOWN'), 
            'DELETE', 
            COALESCE(current_setting('app.current_user', true), 'SYSTEM'), 
            to_jsonb(OLD)
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_orders_audit ON orders;
CREATE TRIGGER trg_orders_audit
AFTER UPDATE OR DELETE ON orders
FOR EACH ROW EXECUTE FUNCTION fn_audit_order_payment_events();

DROP TRIGGER IF EXISTS trg_payments_audit ON payments;
CREATE TRIGGER trg_payments_audit
AFTER UPDATE OR DELETE ON payments
FOR EACH ROW EXECUTE FUNCTION fn_audit_order_payment_events();
