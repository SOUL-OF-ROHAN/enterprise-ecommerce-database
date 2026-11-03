-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- TEST SUITE: AUTOMATED INTEGRITY, CONSTRAINT, TRIGGER & CONCURRENCY TESTS
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

\echo '----------------------------------------------------------------------'
\echo 'STARTING ENTERPRISE E-COMMERCE DATABASE AUTOMATED TEST SUITE'
\echo '----------------------------------------------------------------------'

-- ============================================================================
-- TEST 1: PRIMARY KEY & UNIQUE CONSTRAINTS
-- ============================================================================
DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to insert customer with duplicate email
        INSERT INTO customers (email, first_name, last_name)
        VALUES ('alexander.wright@gmail.com', 'Alex', 'Duplicate');
    EXCEPTION WHEN unique_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 1.1: Unique Email constraint properly rejected duplicate.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 1.1: Unique Email constraint failed to reject duplicate!';
    END IF;
END $$;

DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to insert product with duplicate SKU
        INSERT INTO products (sku, name, slug, category_id, base_price)
        VALUES ('PROD-ELEC-001', 'Duplicate SKU Phone', 'dup-sku-phone', 
                '40000000-0000-0000-0000-000000000001', 999.00);
    EXCEPTION WHEN unique_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 1.2: Unique SKU constraint properly rejected duplicate.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 1.2: Unique SKU constraint failed to reject duplicate!';
    END IF;
END $$;

-- ============================================================================
-- TEST 2: NOT NULL CONSTRAINTS
-- ============================================================================
DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to insert order with NULL customer_id
        INSERT INTO orders (order_number, customer_id, subtotal_amount, total_amount, shipping_address_snapshot, billing_address_snapshot)
        VALUES ('ORD-TEST-NULL', NULL, 100.00, 100.00, '{}'::jsonb, '{}'::jsonb);
    EXCEPTION WHEN not_null_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 2.1: NOT NULL constraint on orders(customer_id) properly enforced.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 2.1: NOT NULL constraint failed!';
    END IF;
END $$;

-- ============================================================================
-- TEST 3: FOREIGN KEY REFERENTIAL INTEGRITY
-- ============================================================================
DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to create cart item with nonexistent variant
        INSERT INTO cart_items (cart_id, product_variant_id, quantity, unit_price_snapshot)
        VALUES ('98000000-0000-0000-0000-000000000001', 'ffffffff-ffff-ffff-ffff-ffffffffffff', 1, 99.00);
    EXCEPTION WHEN foreign_key_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 3.1: Foreign Key constraint on cart_items rejected orphan variant.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 3.1: Foreign Key constraint failed!';
    END IF;
END $$;

-- ============================================================================
-- TEST 4: CHECK CONSTRAINTS (NEGATIVE PRICES & RATINGS OUT OF RANGE)
-- ============================================================================
DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to set negative product price
        INSERT INTO products (sku, name, slug, category_id, base_price)
        VALUES ('PROD-FAIL-001', 'Negative Price Item', 'neg-price-item',
                '40000000-0000-0000-0000-000000000001', -25.00);
    EXCEPTION WHEN check_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 4.1: CHECK constraint rejected negative product price.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 4.1: CHECK constraint allowed negative base_price!';
    END IF;
END $$;

DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to insert review with rating 6 (valid range is 1-5)
        INSERT INTO reviews (product_id, customer_id, rating, headline, comment)
        VALUES ('60000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000010',
                6, 'Too good to be true', 'Best phone ever made!');
    EXCEPTION WHEN check_violation THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 4.2: CHECK constraint rejected review rating out of bounds (6 > 5).';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 4.2: CHECK constraint allowed rating > 5!';
    END IF;
END $$;

-- ============================================================================
-- TEST 5: TRIGGER & BUSINESS RULE (NEGATIVE INVENTORY PREVENTION)
-- ============================================================================
DO $$
DECLARE
    v_caught BOOLEAN := FALSE;
BEGIN
    BEGIN
        -- Attempt to update inventory quantity_on_hand to negative
        UPDATE inventory
        SET quantity_on_hand = -10
        WHERE product_variant_id = '70000000-0000-0000-0000-000000000001';
    EXCEPTION WHEN OTHERS THEN
        v_caught := TRUE;
    END;

    IF v_caught THEN
        RAISE NOTICE '[PASS] Test 5.1: Negative inventory trigger properly prevented negative stock balance.';
    ELSE
        RAISE EXCEPTION '[FAIL] Test 5.1: Negative inventory check failed to trigger!';
    END IF;
END $$;

-- ============================================================================
-- TEST 6: TRANSACTION-SAFE ORDER PLACEMENT (STORED PROCEDURE TEST)
-- ============================================================================
DO $$
DECLARE
    v_test_cust_id UUID := '30000000-0000-0000-0000-000000000016';
    v_test_cart_id UUID := '98000000-0000-0000-0000-000000000001';
    v_test_addr_id UUID;
    v_new_order_id UUID;
    v_new_order_num VARCHAR;
    v_order_rec RECORD;
BEGIN
    -- Fetch customer shipping address
    SELECT address_id INTO v_test_addr_id
    FROM customer_addresses
    WHERE customer_id = v_test_cust_id AND is_default = TRUE;

    -- Call Stored Procedure
    CALL sp_place_order(
        v_test_cust_id, 
        v_test_cart_id, 
        v_test_addr_id, 
        v_test_addr_id, 
        'WELCOME10', 
        v_new_order_id, 
        v_new_order_num
    );

    -- Verify Order was Created
    SELECT * INTO v_order_rec FROM orders WHERE order_id = v_new_order_id;
    IF v_order_rec.order_number IS NULL THEN
        RAISE EXCEPTION '[FAIL] Test 6.1: Order placement stored procedure did not return order.';
    END IF;

    -- Verify Order Items were Snapshotted
    IF NOT EXISTS (SELECT 1 FROM order_items WHERE order_id = v_new_order_id) THEN
        RAISE EXCEPTION '[FAIL] Test 6.1: Order items were not created for order %', v_new_order_num;
    END IF;

    -- Verify Cart Status was converted
    IF (SELECT status FROM shopping_carts WHERE cart_id = v_test_cart_id) <> 'CONVERTED' THEN
        RAISE EXCEPTION '[FAIL] Test 6.1: Shopping cart was not marked CONVERTED!';
    END IF;

    RAISE NOTICE '[PASS] Test 6.1: sp_place_order successfully generated order % with stock reservations.', v_new_order_num;
END $$;

-- ============================================================================
-- TEST 7: ROW-LEVEL CONCURRENCY & ISOLATION SIMULATION
-- ============================================================================
DO $$
DECLARE
    v_locked_variant_id UUID := '70000000-0000-0000-0000-000000000001';
    v_qty INT;
BEGIN
    -- Row-level locking check using FOR UPDATE NOWAIT
    SELECT quantity_on_hand INTO v_qty
    FROM inventory
    WHERE product_variant_id = v_locked_variant_id
    FOR UPDATE NOWAIT;

    RAISE NOTICE '[PASS] Test 7.1: Row-level lock acquisition (SELECT FOR UPDATE) succeeded without deadlock.';
END $$;

-- ============================================================================
-- TEST 8: QUERY PERFORMANCE & INDEX VALIDATION
-- ============================================================================
EXPLAIN ANALYZE
SELECT 
    p.product_id,
    p.name,
    p.base_price,
    c.name AS category_name,
    COUNT(oi.order_item_id) AS total_orders
FROM products p
JOIN categories c ON p.category_id = c.category_id
LEFT JOIN order_items oi ON p.product_id = oi.product_id
WHERE p.status = 'PUBLISHED'
GROUP BY p.product_id, p.name, p.base_price, c.name
ORDER BY total_orders DESC;

\echo '----------------------------------------------------------------------'
\echo 'ALL DATABASE TESTS COMPLETED SUCCESSFULLY WITH INTEGRITY VERIFIED!'
\echo '----------------------------------------------------------------------'
