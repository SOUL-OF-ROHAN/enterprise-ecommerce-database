-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 03: FUNCTIONS AND STORED PROCEDURES (PL/pgSQL)
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- ============================================================================
-- 1. UTILITY FUNCTIONS
-- ============================================================================

-- Function 1.1: Calculate Cart Total & Item Summary
CREATE OR REPLACE FUNCTION fn_calculate_cart_total(p_cart_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_result JSONB;
BEGIN
    SELECT jsonb_build_object(
        'cart_id', p_cart_id,
        'item_count', COALESCE(SUM(ci.quantity), 0),
        'subtotal', COALESCE(SUM(ci.quantity * pv.price), 0.00),
        'currency', 'USD',
        'items', COALESCE(jsonb_agg(
            jsonb_build_object(
                'cart_item_id', ci.cart_item_id,
                'variant_id', pv.variant_id,
                'sku', pv.sku,
                'variant_name', pv.variant_name,
                'quantity', ci.quantity,
                'unit_price', pv.price,
                'line_total', (ci.quantity * pv.price)
            )
        ), '[]'::jsonb)
    )
    INTO v_result
    FROM cart_items ci
    JOIN product_variants pv ON ci.product_variant_id = pv.variant_id
    WHERE ci.cart_id = p_cart_id;

    RETURN v_result;
END;
$$;

-- Function 1.2: Check Available Stock for a Variant
CREATE OR REPLACE FUNCTION fn_check_variant_available_stock(
    p_variant_id UUID, 
    p_warehouse_id UUID DEFAULT NULL
)
RETURNS INT
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_available INT;
BEGIN
    IF p_warehouse_id IS NOT NULL THEN
        SELECT COALESCE(quantity_on_hand - quantity_reserved, 0)
        INTO v_available
        FROM inventory
        WHERE product_variant_id = p_variant_id 
          AND warehouse_id = p_warehouse_id;
    ELSE
        SELECT COALESCE(SUM(quantity_on_hand - quantity_reserved), 0)
        INTO v_available
        FROM inventory
        WHERE product_variant_id = p_variant_id;
    END IF;

    RETURN COALESCE(v_available, 0);
END;
$$;

-- Function 1.3: Validate Coupon & Compute Potential Discount
CREATE OR REPLACE FUNCTION fn_validate_coupon(
    p_coupon_code VARCHAR,
    p_customer_id UUID,
    p_order_subtotal NUMERIC
)
RETURNS TABLE (
    is_valid BOOLEAN,
    coupon_id UUID,
    discount_amount NUMERIC,
    message VARCHAR
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_coupon RECORD;
    v_cust_usage_count INT;
    v_computed_discount NUMERIC := 0.00;
BEGIN
    -- Fetch coupon record
    SELECT * INTO v_coupon
    FROM coupons c
    WHERE UPPER(c.code) = UPPER(p_coupon_code);

    -- Check 1: Exists
    IF v_coupon IS NULL THEN
        RETURN QUERY SELECT FALSE, NULL::UUID, 0.00::NUMERIC, 'Coupon code does not exist.'::VARCHAR;
        RETURN;
    END IF;

    -- Check 2: Active
    IF NOT v_coupon.is_active THEN
        RETURN QUERY SELECT FALSE, v_coupon.coupon_id, 0.00::NUMERIC, 'Coupon is inactive.'::VARCHAR;
        RETURN;
    END IF;

    -- Check 3: Date validity
    IF CURRENT_TIMESTAMP < v_coupon.start_date OR CURRENT_TIMESTAMP > v_coupon.end_date THEN
        RETURN QUERY SELECT FALSE, v_coupon.coupon_id, 0.00::NUMERIC, 'Coupon has expired or is not yet active.'::VARCHAR;
        RETURN;
    END IF;

    -- Check 4: Total usage limit
    IF v_coupon.max_uses_total > 0 AND v_coupon.current_uses_count >= v_coupon.max_uses_total THEN
        RETURN QUERY SELECT FALSE, v_coupon.coupon_id, 0.00::NUMERIC, 'Coupon usage limit has been reached.'::VARCHAR;
        RETURN;
    END IF;

    -- Check 5: Minimum order amount
    IF p_order_subtotal < v_coupon.min_order_amount THEN
        RETURN QUERY SELECT FALSE, v_coupon.coupon_id, 0.00::NUMERIC, 
            ('Minimum order amount for this coupon is $' || v_coupon.min_order_amount)::VARCHAR;
        RETURN;
    END IF;

    -- Check 6: Customer-specific usage limit
    SELECT COUNT(*) INTO v_cust_usage_count
    FROM coupon_usage cu
    WHERE cu.coupon_id = v_coupon.coupon_id 
      AND cu.customer_id = p_customer_id;

    IF v_cust_usage_count >= v_coupon.max_uses_per_customer THEN
        RETURN QUERY SELECT FALSE, v_coupon.coupon_id, 0.00::NUMERIC, 'You have exceeded the usage limit for this coupon.'::VARCHAR;
        RETURN;
    END IF;

    -- Compute discount
    IF v_coupon.discount_type = 'PERCENTAGE' THEN
        v_computed_discount := ROUND((p_order_subtotal * (v_coupon.discount_value / 100.0)), 2);
        IF v_coupon.max_discount_amount IS NOT NULL AND v_computed_discount > v_coupon.max_discount_amount THEN
            v_computed_discount := v_coupon.max_discount_amount;
        END IF;
    ELSE -- FIXED_AMOUNT
        v_computed_discount := LEAST(v_coupon.discount_value, p_order_subtotal);
    END IF;

    RETURN QUERY SELECT TRUE, v_coupon.coupon_id, v_computed_discount, 'Coupon applied successfully.'::VARCHAR;
END;
$$;

-- Function 1.4: Customer Lifetime Analytics Metric
CREATE OR REPLACE FUNCTION fn_get_customer_lifetime_metrics(p_customer_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_metrics JSONB;
BEGIN
    SELECT jsonb_build_object(
        'customer_id', c.customer_id,
        'full_name', c.first_name || ' ' || c.last_name,
        'email', c.email,
        'loyalty_points', COALESCE(cp.loyalty_points, 0),
        'total_orders', COUNT(o.order_id),
        'completed_orders', COUNT(o.order_id) FILTER (WHERE o.order_status = 'DELIVERED'),
        'cancelled_orders', COUNT(o.order_id) FILTER (WHERE o.order_status = 'CANCELLED'),
        'total_spent', COALESCE(SUM(o.total_amount) FILTER (WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')), 0.00),
        'average_order_value', ROUND(COALESCE(AVG(o.total_amount) FILTER (WHERE o.order_status NOT IN ('CANCELLED', 'REFUNDED')), 0.00), 2),
        'first_order_date', MIN(o.placed_at),
        'last_order_date', MAX(o.placed_at)
    )
    INTO v_metrics
    FROM customers c
    LEFT JOIN customer_profiles cp ON c.customer_id = cp.customer_id
    LEFT JOIN orders o ON c.customer_id = o.customer_id
    WHERE c.customer_id = p_customer_id
    GROUP BY c.customer_id, c.first_name, c.last_name, c.email, cp.loyalty_points;

    RETURN v_metrics;
END;
$$;

-- ============================================================================
-- 2. STORED PROCEDURES FOR TRANSACTIONAL OPERATIONS
-- ============================================================================

-- Procedure 2.1: Transaction-Safe Order Placement
CREATE OR REPLACE PROCEDURE sp_place_order(
    IN p_customer_id UUID,
    IN p_cart_id UUID,
    IN p_shipping_address_id UUID,
    IN p_billing_address_id UUID,
    IN p_coupon_code VARCHAR DEFAULT NULL,
    OUT p_order_id UUID,
    OUT p_order_number VARCHAR
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_cart_rec RECORD;
    v_cart_item RECORD;
    v_shipping_addr JSONB;
    v_billing_addr JSONB;
    v_subtotal NUMERIC(12,2) := 0.00;
    v_discount NUMERIC(12,2) := 0.00;
    v_tax NUMERIC(12,2) := 0.00;
    v_shipping_fee NUMERIC(12,2) := 15.00; -- Standard flat rate
    v_total NUMERIC(12,2) := 0.00;
    v_coupon_id UUID := NULL;
    v_coupon_valid BOOLEAN := FALSE;
    v_coupon_msg VARCHAR;
    v_inv_rec RECORD;
    v_seq_val INT;
BEGIN
    -- 1. Validate Cart Exists and is Active
    SELECT * INTO v_cart_rec
    FROM shopping_carts
    WHERE cart_id = p_cart_id AND customer_id = p_customer_id AND status = 'ACTIVE'
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Active shopping cart % not found for customer %', p_cart_id, p_customer_id;
    END IF;

    -- 2. Validate Cart has Items
    IF NOT EXISTS (SELECT 1 FROM cart_items WHERE cart_id = p_cart_id) THEN
        RAISE EXCEPTION 'Shopping cart % is empty. Cannot place order.', p_cart_id;
    END IF;

    -- 3. Snapshot Addresses
    SELECT to_jsonb(a) INTO v_shipping_addr
    FROM customer_addresses a
    WHERE a.address_id = p_shipping_address_id AND a.customer_id = p_customer_id;

    IF v_shipping_addr IS NULL THEN
        RAISE EXCEPTION 'Invalid shipping address % for customer %', p_shipping_address_id, p_customer_id;
    END IF;

    SELECT to_jsonb(a) INTO v_billing_addr
    FROM customer_addresses a
    WHERE a.address_id = p_billing_address_id AND a.customer_id = p_customer_id;

    IF v_billing_addr IS NULL THEN
        v_billing_addr := v_shipping_addr; -- fallback to shipping address
    END IF;

    -- 4. Calculate Subtotal and Lock Variants / Inventory
    FOR v_cart_item IN (
        SELECT ci.product_variant_id, ci.quantity, pv.product_id, pv.sku, 
               pv.variant_name, p.name AS product_name, pv.price
        FROM cart_items ci
        JOIN product_variants pv ON ci.product_variant_id = pv.variant_id
        JOIN products p ON pv.product_id = p.product_id
        WHERE ci.cart_id = p_cart_id
    ) LOOP
        -- Verify inventory with Row-Level Locking (SELECT FOR UPDATE)
        SELECT i.inventory_id, i.warehouse_id, i.quantity_on_hand, i.quantity_reserved
        INTO v_inv_rec
        FROM inventory i
        WHERE i.product_variant_id = v_cart_item.product_variant_id
          AND (i.quantity_on_hand - i.quantity_reserved) >= v_cart_item.quantity
        ORDER BY (i.quantity_on_hand - i.quantity_reserved) DESC
        LIMIT 1
        FOR UPDATE;

        IF NOT FOUND THEN
            RAISE EXCEPTION 'Insufficient stock for product % (Variant SKU: %). Available is less than requested quantity %',
                v_cart_item.product_name, v_cart_item.sku, v_cart_item.quantity;
        END IF;

        v_subtotal := v_subtotal + (v_cart_item.price * v_cart_item.quantity);
    END LOOP;

    -- 5. Free Shipping check (orders over $100)
    IF v_subtotal >= 100.00 THEN
        v_shipping_fee := 0.00;
    END IF;

    -- 6. Validate and apply coupon if provided
    IF p_coupon_code IS NOT NULL AND TRIM(p_coupon_code) <> '' THEN
        SELECT is_valid, coupon_id, discount_amount, message
        INTO v_coupon_valid, v_coupon_id, v_discount, v_coupon_msg
        FROM fn_validate_coupon(p_coupon_code, p_customer_id, v_subtotal);

        IF NOT v_coupon_valid THEN
            RAISE EXCEPTION 'Coupon validation failed: %', v_coupon_msg;
        END IF;
    END IF;

    -- 7. Calculate Tax (Estimated 8.5% on post-discount subtotal)
    v_tax := ROUND(((v_subtotal - v_discount) * 0.085), 2);
    v_total := ROUND((v_subtotal - v_discount + v_tax + v_shipping_fee), 2);

    -- 8. Generate Order Number
    p_order_id := gen_random_uuid();
    v_seq_val := (EXTRACT(EPOCH FROM CURRENT_TIMESTAMP)::BIGINT % 1000000)::INT;
    p_order_number := 'ORD-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-' || LPAD(v_seq_val::TEXT, 6, '0');

    -- 9. Insert Order Record
    INSERT INTO orders (
        order_id, order_number, customer_id, order_status, currency,
        subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount,
        applied_coupon_id, shipping_address_snapshot, billing_address_snapshot,
        customer_notes, placed_at
    ) VALUES (
        p_order_id, p_order_number, p_customer_id, 'PENDING', 'USD',
        v_subtotal, v_discount, v_tax, v_shipping_fee, v_total,
        v_coupon_id, v_shipping_addr, v_billing_addr,
        'Order generated via automated checkout pipeline', CURRENT_TIMESTAMP
    );

    -- 10. Snapshot Order Items & Reserve Inventory
    FOR v_cart_item IN (
        SELECT ci.product_variant_id, ci.quantity, pv.product_id, pv.sku, 
               pv.variant_name, p.name AS product_name, pv.price
        FROM cart_items ci
        JOIN product_variants pv ON ci.product_variant_id = pv.variant_id
        JOIN products p ON pv.product_id = p.product_id
        WHERE ci.cart_id = p_cart_id
    ) LOOP
        -- Insert line item with pricing snapshot
        INSERT INTO order_items (
            order_id, product_variant_id, product_id, product_name, variant_name,
            sku, unit_price, quantity, line_total
        ) VALUES (
            p_order_id, v_cart_item.product_variant_id, v_cart_item.product_id,
            v_cart_item.product_name, v_cart_item.variant_name, v_cart_item.sku,
            v_cart_item.price, v_cart_item.quantity, (v_cart_item.price * v_cart_item.quantity)
        );

        -- Find best warehouse to reserve from
        SELECT i.inventory_id, i.warehouse_id, i.quantity_on_hand, i.quantity_reserved
        INTO v_inv_rec
        FROM inventory i
        WHERE i.product_variant_id = v_cart_item.product_variant_id
          AND (i.quantity_on_hand - i.quantity_reserved) >= v_cart_item.quantity
        ORDER BY (i.quantity_on_hand - i.quantity_reserved) DESC
        LIMIT 1
        FOR UPDATE;

        -- Update reserved stock
        UPDATE inventory
        SET quantity_reserved = quantity_reserved + v_cart_item.quantity,
            updated_at = CURRENT_TIMESTAMP
        WHERE inventory_id = v_inv_rec.inventory_id;

        -- Write Stock Transaction Audit
        INSERT INTO stock_transactions (
            inventory_id, product_variant_id, warehouse_id, transaction_type,
            quantity_change, running_balance, reference_type, reference_id,
            notes, created_by
        ) VALUES (
            v_inv_rec.inventory_id, v_cart_item.product_variant_id, v_inv_rec.warehouse_id,
            'ORDER_RESERVATION', -v_cart_item.quantity, 
            (v_inv_rec.quantity_on_hand - v_inv_rec.quantity_reserved - v_cart_item.quantity),
            'ORDER', p_order_number,
            'Reserved stock for pending order ' || p_order_number, 'CHECKOUT_SYSTEM'
        );
    END LOOP;

    -- 11. Record Coupon Usage if coupon was applied
    IF v_coupon_id IS NOT NULL THEN
        INSERT INTO coupon_usage (coupon_id, customer_id, order_id, discount_applied)
        VALUES (v_coupon_id, p_customer_id, p_order_id, v_discount);
    END IF;

    -- 12. Create Status History Record
    INSERT INTO order_status_history (order_id, old_status, new_status, changed_by, comment)
    VALUES (p_order_id, NULL, 'PENDING', 'CHECKOUT_SYSTEM', 'Order placed successfully. Awaiting payment authorization.');

    -- 13. Initialize Shipping Details Record
    INSERT INTO shipping_details (order_id, carrier_name, shipping_method, shipping_status, shipping_cost)
    VALUES (p_order_id, 'FedEx Enterprise', 'Standard Ground', 'PENDING', v_shipping_fee);

    -- 14. Mark Cart as CONVERTED and Clear Cart Items
    UPDATE shopping_carts SET status = 'CONVERTED', updated_at = CURRENT_TIMESTAMP WHERE cart_id = p_cart_id;
    DELETE FROM cart_items WHERE cart_id = p_cart_id;

    -- 15. Audit Log Entry
    INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, new_values)
    VALUES ('orders', p_order_id::TEXT, 'INSERT', 'CUSTOMER_' || p_customer_id::TEXT,
            jsonb_build_object('order_number', p_order_number, 'total_amount', v_total, 'status', 'PENDING'));

END;
$$;

-- Procedure 2.2: Payment Processing & Settlement
CREATE OR REPLACE PROCEDURE sp_process_payment(
    IN p_order_id UUID,
    IN p_payment_method payment_method_enum,
    IN p_gateway_provider VARCHAR,
    IN p_amount NUMERIC,
    IN p_idempotency_key VARCHAR,
    OUT p_payment_id UUID,
    OUT p_payment_status payment_status_enum
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order RECORD;
    v_existing_payment RECORD;
    v_txn_ref VARCHAR(100);
    v_item RECORD;
BEGIN
    -- Check Idempotency Key to prevent double charges
    IF p_idempotency_key IS NOT NULL THEN
        SELECT * INTO v_existing_payment 
        FROM payments 
        WHERE idempotency_key = p_idempotency_key;

        IF FOUND THEN
            p_payment_id := v_existing_payment.payment_id;
            p_payment_status := v_existing_payment.payment_status;
            RETURN;
        END IF;
    END IF;

    -- Fetch order
    SELECT * INTO v_order 
    FROM orders 
    WHERE order_id = p_order_id 
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % not found', p_order_id;
    END IF;

    IF v_order.order_status NOT IN ('PENDING') THEN
        RAISE EXCEPTION 'Order % is in status %, cannot process payment', p_order_id, v_order.order_status;
    END IF;

    IF p_amount <> v_order.total_amount THEN
        RAISE EXCEPTION 'Payment amount $% does not match order total amount $%', p_amount, v_order.total_amount;
    END IF;

    -- Generate transaction reference
    p_payment_id := gen_random_uuid();
    v_txn_ref := 'TXN-' || TO_CHAR(CURRENT_DATE, 'YYYYMMDD') || '-' || SUBSTRING(gen_random_uuid()::TEXT FROM 1 FOR 8);
    p_payment_status := 'CAPTURED';

    -- Insert Payment Record
    INSERT INTO payments (
        payment_id, order_id, payment_method, gateway_provider,
        transaction_reference, payment_status, currency, amount,
        gateway_response, idempotency_key
    ) VALUES (
        p_payment_id, p_order_id, p_payment_method, p_gateway_provider,
        v_txn_ref, p_payment_status, v_order.currency, p_amount,
        jsonb_build_object('gateway_code', 'AUTH_200', 'message', 'Transaction authorized and captured in sandbox'),
        p_idempotency_key
    );

    -- Insert Payment Transaction Log
    INSERT INTO payment_transactions (
        payment_id, action_type, amount, status, gateway_transaction_id, response_payload
    ) VALUES (
        p_payment_id, 'CAPTURE', p_amount, 'SUCCESS',
        'GW-' || gen_random_uuid()::TEXT,
        jsonb_build_object('provider', p_gateway_provider, 'timestamp', CURRENT_TIMESTAMP)
    );

    -- Deduct actual on-hand inventory (transition from reserved to deducted)
    FOR v_item IN (
        SELECT oi.product_variant_id, oi.quantity 
        FROM order_items oi 
        WHERE oi.order_id = p_order_id
    ) LOOP
        UPDATE inventory
        SET quantity_on_hand = quantity_on_hand - v_item.quantity,
            quantity_reserved = quantity_reserved - v_item.quantity,
            updated_at = CURRENT_TIMESTAMP
        WHERE product_variant_id = v_item.product_variant_id
          AND quantity_reserved >= v_item.quantity;

        -- Record Fulfillment Transaction
        INSERT INTO stock_transactions (
            inventory_id, product_variant_id, warehouse_id, transaction_type,
            quantity_change, running_balance, reference_type, reference_id,
            notes, created_by
        )
        SELECT i.inventory_id, i.product_variant_id, i.warehouse_id,
               'ORDER_FULFILLMENT', -v_item.quantity, i.quantity_on_hand,
               'ORDER', v_order.order_number,
               'Stock deducted upon payment confirmation for ' || v_order.order_number, 'PAYMENT_PROCESSOR'
        FROM inventory i
        WHERE i.product_variant_id = v_item.product_variant_id
        LIMIT 1;
    END LOOP;

    -- Update Order Status
    UPDATE orders 
    SET order_status = 'CONFIRMED', updated_at = CURRENT_TIMESTAMP 
    WHERE order_id = p_order_id;

    -- Record Status History
    INSERT INTO order_status_history (order_id, old_status, new_status, changed_by, comment)
    VALUES (p_order_id, 'PENDING', 'CONFIRMED', 'PAYMENT_PROCESSOR', 'Payment captured via ' || p_payment_method);

    -- Award loyalty points to customer (1 point per whole dollar spent)
    UPDATE customer_profiles
    SET loyalty_points = loyalty_points + FLOOR(p_amount)::INT,
        updated_at = CURRENT_TIMESTAMP
    WHERE customer_id = v_order.customer_id;

END;
$$;

-- Procedure 2.3: Order Cancellation & Inventory Restock
CREATE OR REPLACE PROCEDURE sp_cancel_order(
    IN p_order_id UUID,
    IN p_reason TEXT,
    IN p_cancelled_by VARCHAR DEFAULT 'CUSTOMER'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_order RECORD;
    v_item RECORD;
BEGIN
    SELECT * INTO v_order 
    FROM orders 
    WHERE order_id = p_order_id 
    FOR UPDATE;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Order % does not exist', p_order_id;
    END IF;

    IF v_order.order_status IN ('SHIPPED', 'DELIVERED', 'CANCELLED', 'REFUNDED') THEN
        RAISE EXCEPTION 'Order % cannot be cancelled in status %', p_order_id, v_order.order_status;
    END IF;

    -- Release inventory
    FOR v_item IN (SELECT product_variant_id, quantity FROM order_items WHERE order_id = p_order_id) LOOP
        IF v_order.order_status = 'PENDING' THEN
            -- Only reserved, decrement reserved count
            UPDATE inventory
            SET quantity_reserved = GREATEST(0, quantity_reserved - v_item.quantity),
                updated_at = CURRENT_TIMESTAMP
            WHERE product_variant_id = v_item.product_variant_id;
        ELSIF v_order.order_status IN ('CONFIRMED', 'PROCESSING') THEN
            -- Already deducted on-hand, put back into quantity_on_hand
            UPDATE inventory
            SET quantity_on_hand = quantity_on_hand + v_item.quantity,
                updated_at = CURRENT_TIMESTAMP
            WHERE product_variant_id = v_item.product_variant_id;

            -- Record Restock Transaction
            INSERT INTO stock_transactions (
                inventory_id, product_variant_id, warehouse_id, transaction_type,
                quantity_change, running_balance, reference_type, reference_id,
                notes, created_by
            )
            SELECT i.inventory_id, i.product_variant_id, i.warehouse_id,
                   'RETURN_RESTOCK', v_item.quantity, i.quantity_on_hand,
                   'ORDER_CANCELLATION', v_order.order_number,
                   'Stock returned due to order cancellation: ' || p_reason, p_cancelled_by
            FROM inventory i
            WHERE i.product_variant_id = v_item.product_variant_id
            LIMIT 1;
        END IF;
    END LOOP;

    -- Update Order
    UPDATE orders
    SET order_status = 'CANCELLED',
        cancelled_at = CURRENT_TIMESTAMP,
        cancellation_reason = p_reason,
        updated_at = CURRENT_TIMESTAMP
    WHERE order_id = p_order_id;

    -- Status history
    INSERT INTO order_status_history (order_id, old_status, new_status, changed_by, comment)
    VALUES (p_order_id, v_order.order_status, 'CANCELLED', p_cancelled_by, 'Reason: ' || p_reason);

    -- Log audit
    INSERT INTO audit_logs (entity_name, entity_id, action_type, performed_by, new_values)
    VALUES ('orders', p_order_id::TEXT, 'UPDATE', p_cancelled_by,
            jsonb_build_object('order_id', p_order_id, 'status', 'CANCELLED', 'reason', p_reason));
END;
$$;

-- Procedure 2.4: Warehouse Inventory Replenishment / Restock
CREATE OR REPLACE PROCEDURE sp_restock_inventory(
    IN p_variant_id UUID,
    IN p_warehouse_id UUID,
    IN p_quantity INT,
    IN p_supplier_id UUID,
    IN p_notes TEXT DEFAULT 'Standard PO receipt'
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_inv_id UUID;
    v_new_balance INT;
BEGIN
    IF p_quantity <= 0 THEN
        RAISE EXCEPTION 'Restock quantity must be positive. Received %', p_quantity;
    END IF;

    -- Upsert inventory record
    INSERT INTO inventory (product_variant_id, warehouse_id, quantity_on_hand, quantity_reserved)
    VALUES (p_variant_id, p_warehouse_id, p_quantity, 0)
    ON CONFLICT (product_variant_id, warehouse_id)
    DO UPDATE SET 
        quantity_on_hand = inventory.quantity_on_hand + EXCLUDED.quantity_on_hand,
        updated_at = CURRENT_TIMESTAMP
    RETURNING inventory_id, quantity_on_hand INTO v_inv_id, v_new_balance;

    -- Write stock transaction audit
    INSERT INTO stock_transactions (
        inventory_id, product_variant_id, warehouse_id, transaction_type,
        quantity_change, running_balance, reference_type, reference_id,
        notes, created_by
    ) VALUES (
        v_inv_id, p_variant_id, p_warehouse_id, 'PURCHASE_RECEIPT',
        p_quantity, v_new_balance, 'SUPPLIER_PO', p_supplier_id::TEXT,
        p_notes, 'INVENTORY_MANAGER'
    );
END;
$$;
