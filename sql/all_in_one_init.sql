-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 01: EXTENSIONS, ENUMS, TABLES AND INTEGRITY CONSTRAINTS (DDL)
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

-- 1. DATABASE EXTENSIONS
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Clean-up existing types if rebuilding
DO $$ BEGIN
    -- Module 1: Customer Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'customer_status_enum') THEN
        CREATE TYPE customer_status_enum AS ENUM ('ACTIVE', 'SUSPENDED', 'DELETED', 'PENDING_VERIFICATION');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'address_type_enum') THEN
        CREATE TYPE address_type_enum AS ENUM ('SHIPPING', 'BILLING', 'BOTH');
    END IF;

    -- Module 2: Product Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'product_status_enum') THEN
        CREATE TYPE product_status_enum AS ENUM ('DRAFT', 'PUBLISHED', 'ARCHIVED', 'OUT_OF_STOCK');
    END IF;

    -- Module 3: Inventory Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'stock_transaction_type_enum') THEN
        CREATE TYPE stock_transaction_type_enum AS ENUM (
            'PURCHASE_RECEIPT', 'ORDER_RESERVATION', 'ORDER_FULFILLMENT', 
            'RETURN_RESTOCK', 'ADJUSTMENT', 'TRANSFER_IN', 'TRANSFER_OUT'
        );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'stock_adjustment_reason_enum') THEN
        CREATE TYPE stock_adjustment_reason_enum AS ENUM (
            'DAMAGED', 'EXPIRED', 'COUNT_DISCREPANCY', 'THEFT', 'PROMOTION', 'OTHER'
        );
    END IF;

    -- Module 4: Shopping Cart Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'cart_status_enum') THEN
        CREATE TYPE cart_status_enum AS ENUM ('ACTIVE', 'ABANDONED', 'CONVERTED');
    END IF;

    -- Module 5: Order Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'order_status_enum') THEN
        CREATE TYPE order_status_enum AS ENUM (
            'PENDING', 'CONFIRMED', 'PROCESSING', 'SHIPPED', 
            'DELIVERED', 'CANCELLED', 'REFUNDED'
        );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'shipping_status_enum') THEN
        CREATE TYPE shipping_status_enum AS ENUM (
            'PENDING', 'DISPATCHED', 'IN_TRANSIT', 'OUT_FOR_DELIVERY', 
            'DELIVERED', 'FAILED', 'RETURNED'
        );
    END IF;

    -- Module 6: Payment Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_method_enum') THEN
        CREATE TYPE payment_method_enum AS ENUM (
            'CREDIT_CARD', 'DEBIT_CARD', 'PAYPAL', 'STRIPE_SANDBOX', 
            'APPLE_PAY', 'BANK_TRANSFER'
        );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_status_enum') THEN
        CREATE TYPE payment_status_enum AS ENUM (
            'PENDING', 'AUTHORIZED', 'CAPTURED', 'FAILED', 
            'REFUNDED', 'PARTIALLY_REFUNDED'
        );
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_action_enum') THEN
        CREATE TYPE payment_action_enum AS ENUM ('AUTHORIZE', 'CAPTURE', 'VOID', 'REFUND');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'refund_status_enum') THEN
        CREATE TYPE refund_status_enum AS ENUM ('PENDING', 'PROCESSED', 'FAILED');
    END IF;

    -- Module 7: Discount & Coupon Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'discount_type_enum') THEN
        CREATE TYPE discount_type_enum AS ENUM ('PERCENTAGE', 'FIXED_AMOUNT');
    END IF;

    -- Module 8: Review Management Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'review_status_enum') THEN
        CREATE TYPE review_status_enum AS ENUM ('PENDING', 'APPROVED', 'REJECTED');
    END IF;

    -- Module 9: Wishlist Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'wishlist_priority_enum') THEN
        CREATE TYPE wishlist_priority_enum AS ENUM ('LOW', 'MEDIUM', 'HIGH');
    END IF;

    -- Module 10: Administration Enums
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'audit_action_enum') THEN
        CREATE TYPE audit_action_enum AS ENUM ('INSERT', 'UPDATE', 'DELETE');
    END IF;
END $$;

-- ============================================================================
-- MODULE 1: CUSTOMER MANAGEMENT
-- ============================================================================

-- Table 1.1: Customers
CREATE TABLE IF NOT EXISTS customers (
    customer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    email VARCHAR(255) NOT NULL UNIQUE,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(25),
    status customer_status_enum NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_customer_email_format CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$')
);

-- Table 1.2: Customer Profiles (1:1 with Customers)
CREATE TABLE IF NOT EXISTS customer_profiles (
    profile_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL UNIQUE REFERENCES customers(customer_id) ON DELETE CASCADE,
    date_of_birth DATE,
    gender VARCHAR(20),
    avatar_url TEXT,
    preferences JSONB NOT NULL DEFAULT '{}'::jsonb,
    loyalty_points INT NOT NULL DEFAULT 0 CHECK (loyalty_points >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_customer_dob CHECK (date_of_birth IS NULL OR date_of_birth <= CURRENT_DATE)
);

-- Table 1.3: Customer Addresses (1:N with Customers)
CREATE TABLE IF NOT EXISTS customer_addresses (
    address_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    address_type address_type_enum NOT NULL DEFAULT 'SHIPPING',
    is_default BOOLEAN NOT NULL DEFAULT false,
    recipient_name VARCHAR(150) NOT NULL,
    phone VARCHAR(25) NOT NULL,
    street_line1 VARCHAR(255) NOT NULL,
    street_line2 VARCHAR(255),
    city VARCHAR(100) NOT NULL,
    state_province VARCHAR(100) NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    country_code VARCHAR(2) NOT NULL DEFAULT 'US',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 1.4: Customer Authentication (1:1 with Customers)
CREATE TABLE IF NOT EXISTS customer_authentications (
    auth_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL UNIQUE REFERENCES customers(customer_id) ON DELETE CASCADE,
    password_hash VARCHAR(255) NOT NULL,
    password_salt VARCHAR(100) NOT NULL,
    last_login_at TIMESTAMPTZ,
    failed_login_attempts INT NOT NULL DEFAULT 0 CHECK (failed_login_attempts >= 0),
    is_locked BOOLEAN NOT NULL DEFAULT false,
    email_verified BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 1.5: Customer Roles
CREATE TABLE IF NOT EXISTS customer_roles (
    role_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 1.6: Customer Role Assignments (M:N)
CREATE TABLE IF NOT EXISTS customer_role_assignments (
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES customer_roles(role_id) ON DELETE CASCADE,
    assigned_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (customer_id, role_id)
);

-- ============================================================================
-- MODULE 2: PRODUCT MANAGEMENT
-- ============================================================================

-- Table 2.1: Categories (Self-referencing tree for Subcategories)
CREATE TABLE IF NOT EXISTS categories (
    category_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    parent_id UUID REFERENCES categories(category_id) ON DELETE SET NULL,
    name VARCHAR(100) NOT NULL,
    slug VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 2.2: Brands
CREATE TABLE IF NOT EXISTS brands (
    brand_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL UNIQUE,
    slug VARCHAR(120) NOT NULL UNIQUE,
    description TEXT,
    logo_url TEXT,
    website VARCHAR(255),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 2.3: Products
CREATE TABLE IF NOT EXISTS products (
    product_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    sku VARCHAR(64) NOT NULL UNIQUE,
    name VARCHAR(255) NOT NULL,
    slug VARCHAR(280) NOT NULL UNIQUE,
    brand_id UUID REFERENCES brands(brand_id) ON DELETE SET NULL,
    category_id UUID NOT NULL REFERENCES categories(category_id) ON DELETE RESTRICT,
    description TEXT,
    base_price NUMERIC(12,2) NOT NULL CHECK (base_price >= 0),
    status product_status_enum NOT NULL DEFAULT 'PUBLISHED',
    is_featured BOOLEAN NOT NULL DEFAULT false,
    average_rating NUMERIC(3,2) NOT NULL DEFAULT 0.00 CHECK (average_rating BETWEEN 0.00 AND 5.00),
    rating_count INT NOT NULL DEFAULT 0 CHECK (rating_count >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 2.4: Product Variants
CREATE TABLE IF NOT EXISTS product_variants (
    variant_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    sku VARCHAR(64) NOT NULL UNIQUE,
    variant_name VARCHAR(150) NOT NULL,
    price NUMERIC(12,2) NOT NULL CHECK (price >= 0),
    compare_at_price NUMERIC(12,2) CHECK (compare_at_price IS NULL OR compare_at_price >= price),
    attributes JSONB NOT NULL DEFAULT '{}'::jsonb,
    weight_kg NUMERIC(6,3) DEFAULT 0 CHECK (weight_kg >= 0),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 2.5: Product Images
CREATE TABLE IF NOT EXISTS product_images (
    image_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    variant_id UUID REFERENCES product_variants(variant_id) ON DELETE SET NULL,
    image_url TEXT NOT NULL,
    alt_text VARCHAR(255),
    is_primary BOOLEAN NOT NULL DEFAULT false,
    display_order INT NOT NULL DEFAULT 0 CHECK (display_order >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- MODULE 3: INVENTORY MANAGEMENT
-- ============================================================================

-- Table 3.1: Warehouses
CREATE TABLE IF NOT EXISTS warehouses (
    warehouse_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    warehouse_code VARCHAR(32) NOT NULL UNIQUE,
    name VARCHAR(150) NOT NULL,
    contact_person VARCHAR(100),
    phone VARCHAR(25),
    email VARCHAR(255),
    address_line1 VARCHAR(255) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state_province VARCHAR(100) NOT NULL,
    postal_code VARCHAR(20) NOT NULL,
    country_code VARCHAR(2) NOT NULL DEFAULT 'US',
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 3.2: Suppliers
CREATE TABLE IF NOT EXISTS suppliers (
    supplier_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    company_name VARCHAR(150) NOT NULL,
    contact_name VARCHAR(100),
    email VARCHAR(255) NOT NULL UNIQUE,
    phone VARCHAR(25),
    address TEXT,
    tax_id VARCHAR(50),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 3.3: Supplier Products (M:N)
CREATE TABLE IF NOT EXISTS supplier_products (
    supplier_id UUID NOT NULL REFERENCES suppliers(supplier_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    supplier_sku VARCHAR(100),
    purchase_price NUMERIC(12,2) NOT NULL CHECK (purchase_price >= 0),
    lead_time_days INT NOT NULL DEFAULT 7 CHECK (lead_time_days >= 0),
    PRIMARY KEY (supplier_id, product_id)
);

-- Table 3.4: Inventory (Warehouse-level stock per variant)
CREATE TABLE IF NOT EXISTS inventory (
    inventory_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_variant_id UUID NOT NULL REFERENCES product_variants(variant_id) ON DELETE RESTRICT,
    warehouse_id UUID NOT NULL REFERENCES warehouses(warehouse_id) ON DELETE RESTRICT,
    quantity_on_hand INT NOT NULL DEFAULT 0 CHECK (quantity_on_hand >= 0),
    quantity_reserved INT NOT NULL DEFAULT 0 CHECK (quantity_reserved >= 0),
    reorder_point INT NOT NULL DEFAULT 10 CHECK (reorder_point >= 0),
    reorder_quantity INT NOT NULL DEFAULT 50 CHECK (reorder_quantity > 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unq_variant_warehouse UNIQUE (product_variant_id, warehouse_id),
    CONSTRAINT chk_reserved_lte_on_hand CHECK (quantity_reserved <= quantity_on_hand)
);

-- Table 3.5: Stock Transactions (Full Audit Trail)
CREATE TABLE IF NOT EXISTS stock_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_id UUID NOT NULL REFERENCES inventory(inventory_id) ON DELETE RESTRICT,
    product_variant_id UUID NOT NULL REFERENCES product_variants(variant_id) ON DELETE RESTRICT,
    warehouse_id UUID NOT NULL REFERENCES warehouses(warehouse_id) ON DELETE RESTRICT,
    transaction_type stock_transaction_type_enum NOT NULL,
    quantity_change INT NOT NULL,
    running_balance INT NOT NULL CHECK (running_balance >= 0),
    reference_type VARCHAR(50) NOT NULL,
    reference_id VARCHAR(100) NOT NULL,
    notes TEXT,
    created_by VARCHAR(100) NOT NULL DEFAULT 'SYSTEM',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 3.6: Stock Adjustments
CREATE TABLE IF NOT EXISTS stock_adjustments (
    adjustment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    inventory_id UUID NOT NULL REFERENCES inventory(inventory_id) ON DELETE RESTRICT,
    reason_code stock_adjustment_reason_enum NOT NULL,
    quantity_adjusted INT NOT NULL,
    previous_quantity INT NOT NULL CHECK (previous_quantity >= 0),
    new_quantity INT NOT NULL CHECK (new_quantity >= 0),
    approved_by VARCHAR(100) NOT NULL,
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- MODULE 4: SHOPPING CART MANAGEMENT
-- ============================================================================

-- Table 4.1: Shopping Carts
CREATE TABLE IF NOT EXISTS shopping_carts (
    cart_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID REFERENCES customers(customer_id) ON DELETE CASCADE,
    session_token VARCHAR(255),
    status cart_status_enum NOT NULL DEFAULT 'ACTIVE',
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 4.2: Cart Items
CREATE TABLE IF NOT EXISTS cart_items (
    cart_item_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    cart_id UUID NOT NULL REFERENCES shopping_carts(cart_id) ON DELETE CASCADE,
    product_variant_id UUID NOT NULL REFERENCES product_variants(variant_id) ON DELETE CASCADE,
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price_snapshot NUMERIC(12,2) NOT NULL CHECK (unit_price_snapshot >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unq_cart_variant UNIQUE (cart_id, product_variant_id)
);

-- ============================================================================
-- MODULE 7: DISCOUNT AND COUPON MANAGEMENT (Placed before Orders for FK)
-- ============================================================================

-- Table 7.1: Coupons
CREATE TABLE IF NOT EXISTS coupons (
    coupon_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    code VARCHAR(50) NOT NULL UNIQUE,
    description VARCHAR(255),
    discount_type discount_type_enum NOT NULL,
    discount_value NUMERIC(10,2) NOT NULL CHECK (discount_value > 0),
    min_order_amount NUMERIC(10,2) NOT NULL DEFAULT 0.00 CHECK (min_order_amount >= 0),
    max_discount_amount NUMERIC(10,2) CHECK (max_discount_amount IS NULL OR max_discount_amount > 0),
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ NOT NULL,
    max_uses_total INT NOT NULL DEFAULT 100 CHECK (max_uses_total >= 0),
    current_uses_count INT NOT NULL DEFAULT 0 CHECK (current_uses_count >= 0),
    max_uses_per_customer INT NOT NULL DEFAULT 1 CHECK (max_uses_per_customer > 0),
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_coupon_dates CHECK (end_date > start_date),
    CONSTRAINT chk_uses_not_exceeded CHECK (max_uses_total = 0 OR current_uses_count <= max_uses_total)
);

-- Table 7.3: Catalog Discounts
CREATE TABLE IF NOT EXISTS discounts (
    discount_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(100) NOT NULL,
    discount_type discount_type_enum NOT NULL,
    discount_value NUMERIC(10,2) NOT NULL CHECK (discount_value > 0),
    applies_to VARCHAR(20) NOT NULL CHECK (applies_to IN ('PRODUCT', 'CATEGORY', 'ALL')),
    target_id UUID,
    start_date TIMESTAMPTZ NOT NULL,
    end_date TIMESTAMPTZ NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_discount_dates CHECK (end_date > start_date)
);

-- ============================================================================
-- MODULE 5: ORDER MANAGEMENT
-- ============================================================================

-- Table 5.1: Orders
CREATE TABLE IF NOT EXISTS orders (
    order_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_number VARCHAR(32) NOT NULL UNIQUE,
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_status order_status_enum NOT NULL DEFAULT 'PENDING',
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    subtotal_amount NUMERIC(12,2) NOT NULL CHECK (subtotal_amount >= 0),
    discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (discount_amount >= 0),
    tax_amount NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (tax_amount >= 0),
    shipping_fee NUMERIC(12,2) NOT NULL DEFAULT 0.00 CHECK (shipping_fee >= 0),
    total_amount NUMERIC(12,2) NOT NULL CHECK (total_amount >= 0),
    applied_coupon_id UUID REFERENCES coupons(coupon_id) ON DELETE SET NULL,
    shipping_address_snapshot JSONB NOT NULL,
    billing_address_snapshot JSONB NOT NULL,
    customer_notes TEXT,
    internal_notes TEXT,
    placed_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    cancelled_at TIMESTAMPTZ,
    cancellation_reason TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 5.2: Order Items
CREATE TABLE IF NOT EXISTS order_items (
    order_item_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    product_variant_id UUID NOT NULL REFERENCES product_variants(variant_id) ON DELETE RESTRICT,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE RESTRICT,
    product_name VARCHAR(255) NOT NULL,
    variant_name VARCHAR(150) NOT NULL,
    sku VARCHAR(64) NOT NULL,
    unit_price NUMERIC(12,2) NOT NULL CHECK (unit_price >= 0),
    quantity INT NOT NULL CHECK (quantity > 0),
    line_total NUMERIC(12,2) NOT NULL CHECK (line_total >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 5.3: Order Status History
CREATE TABLE IF NOT EXISTS order_status_history (
    history_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE CASCADE,
    old_status order_status_enum,
    new_status order_status_enum NOT NULL,
    changed_by VARCHAR(100) NOT NULL DEFAULT 'SYSTEM',
    comment TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 5.4: Shipping Details (1:1 with Orders)
CREATE TABLE IF NOT EXISTS shipping_details (
    shipping_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL UNIQUE REFERENCES orders(order_id) ON DELETE CASCADE,
    carrier_name VARCHAR(100) NOT NULL,
    tracking_number VARCHAR(100),
    shipping_method VARCHAR(50) NOT NULL,
    estimated_delivery_date DATE,
    actual_delivery_date TIMESTAMPTZ,
    shipping_status shipping_status_enum NOT NULL DEFAULT 'PENDING',
    shipping_cost NUMERIC(10,2) NOT NULL DEFAULT 0.00 CHECK (shipping_cost >= 0),
    label_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 7.2: Coupon Usage Records
CREATE TABLE IF NOT EXISTS coupon_usage (
    usage_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    coupon_id UUID NOT NULL REFERENCES coupons(coupon_id) ON DELETE RESTRICT,
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT,
    discount_applied NUMERIC(10,2) NOT NULL CHECK (discount_applied >= 0),
    used_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unq_coupon_order UNIQUE (order_id)
);

-- ============================================================================
-- MODULE 6: PAYMENT MANAGEMENT
-- ============================================================================

-- Table 6.1: Payments
CREATE TABLE IF NOT EXISTS payments (
    payment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT,
    payment_method payment_method_enum NOT NULL,
    gateway_provider VARCHAR(50) NOT NULL DEFAULT 'STRIPE_SANDBOX',
    transaction_reference VARCHAR(100) NOT NULL UNIQUE,
    payment_status payment_status_enum NOT NULL DEFAULT 'PENDING',
    currency VARCHAR(3) NOT NULL DEFAULT 'USD',
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    gateway_response JSONB,
    idempotency_key VARCHAR(100) UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 6.2: Payment Transactions (Audit of Gateway Interactions)
CREATE TABLE IF NOT EXISTS payment_transactions (
    transaction_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id UUID NOT NULL REFERENCES payments(payment_id) ON DELETE CASCADE,
    action_type payment_action_enum NOT NULL,
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    status VARCHAR(20) NOT NULL,
    gateway_transaction_id VARCHAR(100),
    response_payload JSONB,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 6.3: Refunds
CREATE TABLE IF NOT EXISTS refunds (
    refund_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    payment_id UUID NOT NULL REFERENCES payments(payment_id) ON DELETE RESTRICT,
    order_id UUID NOT NULL REFERENCES orders(order_id) ON DELETE RESTRICT,
    refund_reference VARCHAR(100) NOT NULL UNIQUE,
    amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
    reason TEXT NOT NULL,
    status refund_status_enum NOT NULL DEFAULT 'PENDING',
    processed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- MODULE 8: PRODUCT REVIEW MANAGEMENT
-- ============================================================================

-- Table 8.1: Product Reviews
CREATE TABLE IF NOT EXISTS reviews (
    review_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE RESTRICT,
    order_item_id UUID REFERENCES order_items(order_item_id) ON DELETE SET NULL,
    rating INT NOT NULL CHECK (rating BETWEEN 1 AND 5),
    headline VARCHAR(200) NOT NULL,
    comment TEXT NOT NULL,
    is_verified_purchase BOOLEAN NOT NULL DEFAULT false,
    status review_status_enum NOT NULL DEFAULT 'APPROVED',
    helpful_votes INT NOT NULL DEFAULT 0 CHECK (helpful_votes >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unq_product_customer_review UNIQUE (product_id, customer_id)
);

-- Table 8.2: Review Responses (1:1 with Review)
CREATE TABLE IF NOT EXISTS review_responses (
    response_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    review_id UUID NOT NULL UNIQUE REFERENCES reviews(review_id) ON DELETE CASCADE,
    responder_type VARCHAR(50) NOT NULL DEFAULT 'ADMIN',
    responder_id VARCHAR(100) NOT NULL,
    response_text TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- ============================================================================
-- MODULE 9: WISHLIST MANAGEMENT
-- ============================================================================

-- Table 9.1: Wishlists
CREATE TABLE IF NOT EXISTS wishlists (
    wishlist_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES customers(customer_id) ON DELETE CASCADE,
    name VARCHAR(100) NOT NULL DEFAULT 'My Wishlist',
    is_public BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 9.2: Wishlist Items
CREATE TABLE IF NOT EXISTS wishlist_items (
    wishlist_item_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    wishlist_id UUID NOT NULL REFERENCES wishlists(wishlist_id) ON DELETE CASCADE,
    product_id UUID NOT NULL REFERENCES products(product_id) ON DELETE CASCADE,
    priority wishlist_priority_enum NOT NULL DEFAULT 'MEDIUM',
    notes TEXT,
    added_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT unq_wishlist_product UNIQUE (wishlist_id, product_id)
);

-- ============================================================================
-- MODULE 10: ADMINISTRATION AND AUDITING (RBAC)
-- ============================================================================

-- Table 10.1: Administrators
CREATE TABLE IF NOT EXISTS administrators (
    admin_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    username VARCHAR(50) NOT NULL UNIQUE,
    email VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    full_name VARCHAR(100) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT true,
    last_login_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 10.2: Admin Roles
CREATE TABLE IF NOT EXISTS roles (
    role_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    role_name VARCHAR(50) NOT NULL UNIQUE,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 10.3: Permissions
CREATE TABLE IF NOT EXISTS permissions (
    permission_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    permission_code VARCHAR(100) NOT NULL UNIQUE,
    module_name VARCHAR(50) NOT NULL,
    description TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Table 10.4: Role Permissions (M:N)
CREATE TABLE IF NOT EXISTS role_permissions (
    role_id UUID NOT NULL REFERENCES roles(role_id) ON DELETE CASCADE,
    permission_id UUID NOT NULL REFERENCES permissions(permission_id) ON DELETE CASCADE,
    PRIMARY KEY (role_id, permission_id)
);

-- Table 10.5: Administrator Role Assignments (M:N)
CREATE TABLE IF NOT EXISTS admin_role_assignments (
    admin_id UUID NOT NULL REFERENCES administrators(admin_id) ON DELETE CASCADE,
    role_id UUID NOT NULL REFERENCES roles(role_id) ON DELETE CASCADE,
    PRIMARY KEY (admin_id, role_id)
);

-- Table 10.6: Audit Logs
CREATE TABLE IF NOT EXISTS audit_logs (
    log_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    entity_name VARCHAR(100) NOT NULL,
    entity_id VARCHAR(100) NOT NULL,
    action_type audit_action_enum NOT NULL,
    performed_by VARCHAR(100) NOT NULL DEFAULT 'SYSTEM',
    old_values JSONB,
    new_values JSONB,
    ip_address INET,
    user_agent TEXT,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);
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
-- ============================================================================
-- ENTERPRISE E-COMMERCE DATABASE MANAGEMENT SYSTEM
-- SCRIPT 06: PRODUCTION-GRADE SAMPLE DATA SEEDING (DML)
-- Contains: 20 Customers, 30 Products, 8 Categories, 5 Suppliers, 
--           15 Orders, 10 Coupons, Inventory, Payments, Reviews & RBAC
-- RDBMS Target: PostgreSQL 14 / 15 / 16 / 17
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. SEED RBAC: ROLES, PERMISSIONS & ADMINISTRATORS
-- ============================================================================

INSERT INTO customer_roles (role_id, role_name, description) VALUES
('10000000-0000-0000-0000-000000000001', 'CUSTOMER', 'Standard registered retail customer'),
('10000000-0000-0000-0000-000000000002', 'VIP_CUSTOMER', 'High-volume customer with premium tier benefits'),
('10000000-0000-0000-0000-000000000003', 'WHOLESALE', 'Commercial wholesale B2B buyer')
ON CONFLICT (role_name) DO NOTHING;

INSERT INTO roles (role_id, role_name, description) VALUES
('20000000-0000-0000-0000-000000000001', 'SUPER_ADMIN', 'Full system access and database administration'),
('20000000-0000-0000-0000-000000000002', 'CATALOG_MANAGER', 'Manages products, categories, brands, and promotions'),
('20000000-0000-0000-0000-000000000003', 'FULFILLMENT_OPERATOR', 'Manages inventory, warehouses, and order shipments'),
('20000000-0000-0000-0000-000000000004', 'CUSTOMER_SUPPORT', 'Handles reviews, customer inquiries, and order refunds')
ON CONFLICT (role_name) DO NOTHING;

INSERT INTO permissions (permission_id, permission_code, module_name, description) VALUES
('21000000-0000-0000-0000-000000000001', 'catalog:write', 'CATALOG', 'Create and modify catalog items'),
('21000000-0000-0000-0000-000000000002', 'inventory:update', 'INVENTORY', 'Adjust and receive warehouse stock'),
('21000000-0000-0000-0000-000000000003', 'orders:manage', 'ORDERS', 'Process and modify customer orders'),
('21000000-0000-0000-0000-000000000004', 'finance:refund', 'PAYMENTS', 'Issue refunds and payment adjustments'),
('21000000-0000-0000-0000-000000000005', 'system:admin', 'ADMIN', 'Superuser system maintenance')
ON CONFLICT (permission_code) DO NOTHING;

INSERT INTO role_permissions (role_id, permission_id) VALUES
('20000000-0000-0000-0000-000000000001', '21000000-0000-0000-0000-000000000001'),
('20000000-0000-0000-0000-000000000001', '21000000-0000-0000-0000-000000000002'),
('20000000-0000-0000-0000-000000000001', '21000000-0000-0000-0000-000000000003'),
('20000000-0000-0000-0000-000000000001', '21000000-0000-0000-0000-000000000004'),
('20000000-0000-0000-0000-000000000001', '21000000-0000-0000-0000-000000000005'),
('20000000-0000-0000-0000-000000000002', '21000000-0000-0000-0000-000000000001'),
('20000000-0000-0000-0000-000000000003', '21000000-0000-0000-0000-000000000002'),
('20000000-0000-0000-0000-000000000003', '21000000-0000-0000-0000-000000000003'),
('20000000-0000-0000-0000-000000000004', '21000000-0000-0000-0000-000000000004')
ON CONFLICT DO NOTHING;

INSERT INTO administrators (admin_id, username, email, password_hash, full_name) VALUES
('22000000-0000-0000-0000-000000000001', 'admin_sarah', 'sarah.jenkins@enterprise-store.com', '$2a$12$e8F0sM8e4v4O1Fj9k0qE.u9gXvN8l0R1.qU8iZtK1d2s3a4f5g6h7', 'Sarah Jenkins'),
('22000000-0000-0000-0000-000000000002', 'catalog_alex', 'alex.rivera@enterprise-store.com', '$2a$12$e8F0sM8e4v4O1Fj9k0qE.u9gXvN8l0R1.qU8iZtK1d2s3a4f5g6h7', 'Alex Rivera')
ON CONFLICT (username) DO NOTHING;

INSERT INTO admin_role_assignments (admin_id, role_id) VALUES
('22000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000001'),
('22000000-0000-0000-0000-000000000002', '20000000-0000-0000-0000-000000000002')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 2. SEED 20 CUSTOMERS, PROFILES, ADDRESSES & AUTHENTICATION
-- ============================================================================

INSERT INTO customers (customer_id, email, first_name, last_name, phone, status, created_at) VALUES
('30000000-0000-0000-0000-000000000001', 'alexander.wright@gmail.com', 'Alexander', 'Wright', '+1-202-555-0143', 'ACTIVE', '2026-01-10 09:15:00+00'),
('30000000-0000-0000-0000-000000000002', 'sophia.chen@outlook.com', 'Sophia', 'Chen', '+1-202-555-0182', 'ACTIVE', '2026-01-12 11:20:00+00'),
('30000000-0000-0000-0000-000000000003', 'marcus.vance@yahoo.com', 'Marcus', 'Vance', '+1-202-555-0199', 'ACTIVE', '2026-01-15 14:05:00+00'),
('30000000-0000-0000-0000-000000000004', 'elena.rostova@icloud.com', 'Elena', 'Rostova', '+1-202-555-0177', 'ACTIVE', '2026-01-20 08:30:00+00'),
('30000000-0000-0000-0000-000000000005', 'david.kim@protonmail.com', 'David', 'Kim', '+1-202-555-0131', 'ACTIVE', '2026-01-22 16:45:00+00'),
('30000000-0000-0000-0000-000000000006', 'olivia.martinez@gmail.com', 'Olivia', 'Martinez', '+1-202-555-0112', 'ACTIVE', '2026-02-01 10:10:00+00'),
('30000000-0000-0000-0000-000000000007', 'james.wilson@gmail.com', 'James', 'Wilson', '+1-202-555-0164', 'ACTIVE', '2026-02-05 13:25:00+00'),
('30000000-0000-0000-0000-000000000008', 'emily.taylor@live.com', 'Emily', 'Taylor', '+1-202-555-0158', 'ACTIVE', '2026-02-10 17:15:00+00'),
('30000000-0000-0000-0000-000000000009', 'lucas.garcia@gmail.com', 'Lucas', 'Garcia', '+1-202-555-0149', 'ACTIVE', '2026-02-14 12:00:00+00'),
('30000000-0000-0000-0000-000000000010', 'isabella.moore@outlook.com', 'Isabella', 'Moore', '+1-202-555-0128', 'ACTIVE', '2026-02-18 09:40:00+00'),
('30000000-0000-0000-0000-000000000011', 'benjamin.clark@gmail.com', 'Benjamin', 'Clark', '+1-202-555-0105', 'ACTIVE', '2026-02-22 15:30:00+00'),
('30000000-0000-0000-0000-000000000012', 'mia.anderson@yahoo.com', 'Mia', 'Anderson', '+1-202-555-0136', 'ACTIVE', '2026-03-01 11:15:00+00'),
('30000000-0000-0000-0000-000000000013', 'henry.thomas@gmail.com', 'Henry', 'Thomas', '+1-202-555-0193', 'ACTIVE', '2026-03-05 14:50:00+00'),
('30000000-0000-0000-0000-000000000014', 'charlotte.jackson@icloud.com', 'Charlotte', 'Jackson', '+1-202-555-0174', 'ACTIVE', '2026-03-10 08:20:00+00'),
('30000000-0000-0000-0000-000000000015', 'liam.white@outlook.com', 'Liam', 'White', '+1-202-555-0185', 'ACTIVE', '2026-03-15 16:10:00+00'),
('30000000-0000-0000-0000-000000000016', 'amara.okafor@gmail.com', 'Amara', 'Okafor', '+1-202-555-0161', 'ACTIVE', '2026-03-18 10:05:00+00'),
('30000000-0000-0000-0000-000000000017', 'noah.harris@gmail.com', 'Noah', 'Harris', '+1-202-555-0147', 'ACTIVE', '2026-03-22 13:40:00+00'),
('30000000-0000-0000-0000-000000000018', 'ava.martin@protonmail.com', 'Ava', 'Martin', '+1-202-555-0123', 'ACTIVE', '2026-03-25 17:00:00+00'),
('30000000-0000-0000-0000-000000000019', 'ethan.lee@yahoo.com', 'Ethan', 'Lee', '+1-202-555-0118', 'ACTIVE', '2026-03-28 12:35:00+00'),
('30000000-0000-0000-0000-000000000020', 'zoe.patel@gmail.com', 'Zoe', 'Patel', '+1-202-555-0190', 'ACTIVE', '2026-04-01 09:00:00+00')
ON CONFLICT (email) DO NOTHING;

-- Seed Customer Profiles
INSERT INTO customer_profiles (customer_id, date_of_birth, gender, loyalty_points, preferences) VALUES
('30000000-0000-0000-0000-000000000001', '1988-04-12', 'Male', 150, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000002', '1992-08-25', 'Female', 320, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000003', '1985-11-30', 'Male', 40, '{"newsletter": false, "theme": "system", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000004', '1995-02-14', 'Female', 580, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000005', '1990-06-19', 'Male', 210, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000006', '1993-09-08', 'Female', 90, '{"newsletter": false, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000007', '1982-12-03', 'Male', 450, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000008', '1996-05-21', 'Female', 125, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000009', '1991-03-15', 'Male', 65, '{"newsletter": false, "theme": "system", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000010', '1989-07-27', 'Female', 840, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000011', '1994-10-10', 'Male', 310, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000012', '1997-01-05', 'Female', 180, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000013', '1986-09-17', 'Male', 95, '{"newsletter": false, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000014', '1998-12-22', 'Female', 410, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000015', '1987-03-30', 'Male', 720, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000016', '1995-08-14', 'Female', 230, '{"newsletter": true, "theme": "system", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000017', '1990-11-09', 'Male', 50, '{"newsletter": false, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000018', '1993-04-18', 'Female', 360, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000019', '1984-06-29', 'Male', 190, '{"newsletter": true, "theme": "dark", "preferred_currency": "USD"}'::jsonb),
('30000000-0000-0000-0000-000000000020', '1996-10-02', 'Female', 510, '{"newsletter": true, "theme": "light", "preferred_currency": "USD"}'::jsonb)
ON CONFLICT (customer_id) DO NOTHING;

-- Seed Customer Authentication
INSERT INTO customer_authentications (customer_id, password_hash, password_salt, email_verified)
SELECT customer_id, 
       '$2a$12$KIXeUjE0a1b2c3d4e5f6g7h8i9j0k1l2m3n4o5p6q7r8s9t0u1v2w', 
       'salt_sec_' || SUBSTRING(customer_id::TEXT FROM 1 FOR 8),
       TRUE
FROM customers
ON CONFLICT (customer_id) DO NOTHING;

-- Seed Customer Addresses (Default Shipping and Billing)
INSERT INTO customer_addresses (customer_id, address_type, is_default, recipient_name, phone, street_line1, city, state_province, postal_code, country_code) VALUES
('30000000-0000-0000-0000-000000000001', 'SHIPPING', TRUE, 'Alexander Wright', '+1-202-555-0143', '742 Evergreen Terrace', 'Springfield', 'OR', '97477', 'US'),
('30000000-0000-0000-0000-000000000001', 'BILLING', FALSE, 'Alexander Wright', '+1-202-555-0143', '100 Financial Way, Suite 400', 'Portland', 'OR', '97201', 'US'),
('30000000-0000-0000-0000-000000000002', 'BOTH', TRUE, 'Sophia Chen', '+1-202-555-0182', '55 Market Street, Apt 14B', 'San Francisco', 'CA', '94105', 'US'),
('30000000-0000-0000-0000-000000000003', 'SHIPPING', TRUE, 'Marcus Vance', '+1-202-555-0199', '1280 Michigan Ave', 'Chicago', 'IL', '60605', 'US'),
('30000000-0000-0000-0000-000000000004', 'BOTH', TRUE, 'Elena Rostova', '+1-202-555-0177', '450 Lexington Ave', 'New York', 'NY', '10017', 'US'),
('30000000-0000-0000-0000-000000000005', 'BOTH', TRUE, 'David Kim', '+1-202-555-0131', '2100 Ross Ave', 'Dallas', 'TX', '75201', 'US'),
('30000000-0000-0000-0000-000000000006', 'SHIPPING', TRUE, 'Olivia Martinez', '+1-202-555-0112', '801 Brickell Bay Dr', 'Miami', 'FL', '33131', 'US'),
('30000000-0000-0000-0000-000000000007', 'BOTH', TRUE, 'James Wilson', '+1-202-555-0164', '1201 3rd Ave', 'Seattle', 'WA', '98101', 'US'),
('30000000-0000-0000-0000-000000000008', 'SHIPPING', TRUE, 'Emily Taylor', '+1-202-555-0158', '600 Congress Ave', 'Austin', 'TX', '78701', 'US'),
('30000000-0000-0000-0000-000000000009', 'BOTH', TRUE, 'Lucas Garcia', '+1-202-555-0149', '1717 Arch Street', 'Philadelphia', 'PA', '19103', 'US'),
('30000000-0000-0000-0000-000000000010', 'BOTH', TRUE, 'Isabella Moore', '+1-202-555-0128', '100 Federal Street', 'Boston', 'MA', '02110', 'US'),
('30000000-0000-0000-0000-000000000011', 'SHIPPING', TRUE, 'Benjamin Clark', '+1-202-555-0105', '1111 Lincoln Rd', 'Miami Beach', 'FL', '33139', 'US'),
('30000000-0000-0000-0000-000000000012', 'BOTH', TRUE, 'Mia Anderson', '+1-202-555-0136', '700 17th Street', 'Denver', 'CO', '80202', 'US'),
('30000000-0000-0000-0000-000000000013', 'SHIPPING', TRUE, 'Henry Thomas', '+1-202-555-0193', '901 Main Street', 'Kansas City', 'MO', '64105', 'US'),
('30000000-0000-0000-0000-000000000014', 'BOTH', TRUE, 'Charlotte Jackson', '+1-202-555-0174', '200 South Biscayne Blvd', 'Miami', 'FL', '33131', 'US'),
('30000000-0000-0000-0000-000000000015', 'BOTH', TRUE, 'Liam White', '+1-202-555-0185', '191 Peachtree St NE', 'Atlanta', 'GA', '30303', 'US'),
('30000000-0000-0000-0000-000000000016', 'SHIPPING', TRUE, 'Amara Okafor', '+1-202-555-0161', '601 S Figueroa St', 'Los Angeles', 'CA', '90017', 'US'),
('30000000-0000-0000-0000-000000000017', 'BOTH', TRUE, 'Noah Harris', '+1-202-555-0147', '333 W Wacker Dr', 'Chicago', 'IL', '60606', 'US'),
('30000000-0000-0000-0000-000000000018', 'SHIPPING', TRUE, 'Ava Martin', '+1-202-555-0123', '505 5th Ave', 'New York', 'NY', '10017', 'US'),
('30000000-0000-0000-0000-000000000019', 'BOTH', TRUE, 'Ethan Lee', '+1-202-555-0118', '1100 Louisiana St', 'Houston', 'TX', '77002', 'US'),
('30000000-0000-0000-0000-000000000020', 'BOTH', TRUE, 'Zoe Patel', '+1-202-555-0190', '401 E Las Olas Blvd', 'Fort Lauderdale', 'FL', '33301', 'US');

-- Seed Customer Role Assignments
INSERT INTO customer_role_assignments (customer_id, role_id)
SELECT customer_id, '10000000-0000-0000-0000-000000000001'::UUID FROM customers;

-- Make customer 4 and 10 VIP
INSERT INTO customer_role_assignments (customer_id, role_id) VALUES
('30000000-0000-0000-0000-000000000004', '10000000-0000-0000-0000-000000000002'),
('30000000-0000-0000-0000-000000000010', '10000000-0000-0000-0000-000000000002')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 3. SEED 8 CATEGORIES & SUBCATEGORIES
-- ============================================================================

INSERT INTO categories (category_id, parent_id, name, slug, description) VALUES
('40000000-0000-0000-0000-000000000001', NULL, 'Consumer Electronics', 'consumer-electronics', 'Cutting-edge personal tech, audio, and devices'),
('40000000-0000-0000-0000-000000000002', NULL, 'Fashion & Apparel', 'fashion-apparel', 'Designer fashion, outerwear, and everyday apparel'),
('40000000-0000-0000-0000-000000000003', NULL, 'Home & Kitchen', 'home-kitchen', 'Modern kitchenware, home decor, and smart appliances'),
('40000000-0000-0000-0000-000000000004', NULL, 'Sports & Fitness', 'sports-fitness', 'Activewear, gym equipment, and outdoor gear'),
('40000000-0000-0000-0000-000000000005', NULL, 'Beauty & Wellness', 'beauty-wellness', 'Premium organic skincare, cosmetics, and self-care'),
('40000000-0000-0000-0000-000000000006', NULL, 'Books & Media', 'books-media', 'Hardcovers, technology manuals, and literature'),
('40000000-0000-0000-0000-000000000007', NULL, 'Toys & Collectibles', 'toys-collectibles', 'Board games, puzzles, and hobby figures'),
('40000000-0000-0000-0000-000000000008', NULL, 'Gourmet Food & Pantry', 'gourmet-food-pantry', 'Artisanal roasts, organic snacks, and pantry staples'),

-- Subcategories
('40000000-0000-0000-0000-000000000011', '40000000-0000-0000-0000-000000000001', 'Smartphones & Accessories', 'smartphones-accessories', 'Flagship phones, chargers, and cases'),
('40000000-0000-0000-0000-000000000012', '40000000-0000-0000-0000-000000000001', 'Audio & Headphones', 'audio-headphones', 'Noise cancelling headphones and audiophile gear'),
('40000000-0000-0000-0000-000000000013', '40000000-0000-0000-0000-000000000002', 'Men Outerwear', 'men-outerwear', 'Jackets, parkas, and performance coats'),
('40000000-0000-0000-0000-000000000014', '40000000-0000-0000-0000-000000000003', 'Coffee Makers & Roasters', 'coffee-makers-roasters', 'Espresso machines, grinders, and pour-overs')
ON CONFLICT (slug) DO NOTHING;

-- ============================================================================
-- 4. SEED BRANDS & SUPPLIERS
-- ============================================================================

INSERT INTO brands (brand_id, name, slug, description, website) VALUES
('50000000-0000-0000-0000-000000000001', 'Apple', 'apple', 'Premium personal computing and smartphones', 'https://www.apple.com'),
('50000000-0000-0000-0000-000000000002', 'Sony Electronics', 'sony-electronics', 'Pioneering audiovisual and gaming hardware', 'https://www.sony.com'),
('50000000-0000-0000-0000-000000000003', 'Patagonia', 'patagonia', 'Sustainable outdoor clothing and gear', 'https://www.patagonia.com'),
('50000000-0000-0000-0000-000000000004', 'Nike', 'nike', 'Performance athletic footwear and sports apparel', 'https://www.nike.com'),
('50000000-0000-0000-0000-000000000005', 'KitchenAid', 'kitchenaid', 'Legendary culinary appliances and mixers', 'https://www.kitchenaid.com'),
('50000000-0000-0000-0000-000000000006', 'O’Reilly Media', 'oreilly-media', 'Premier technical books and developer learning', 'https://www.oreilly.com')
ON CONFLICT (slug) DO NOTHING;

INSERT INTO suppliers (supplier_id, company_name, contact_name, email, phone, address, tax_id) VALUES
('51000000-0000-0000-0000-000000000001', 'Apex Global Logistics Corp', 'Robert Chen', 'supply@apexlogisticscorp.com', '+1-800-555-0101', '100 Industrial Pkwy, Newark, NJ', 'TAX-US-991201'),
('51000000-0000-0000-0000-000000000002', 'TechDistro Global Inc', 'Elena Morales', 'orders@techdistroglobal.com', '+1-800-555-0102', '4550 Technology Way, San Jose, CA', 'TAX-US-882319'),
('51000000-0000-0000-0000-000000000003', 'Nordic Apparel Ltd', 'Lars Lindqvist', 'b2b@nordicapparel.se', '+1-800-555-0103', '77 Fashion Blvd, New York, NY', 'TAX-US-773412'),
('51000000-0000-0000-0000-000000000004', 'Global HomeCraft Supplies', 'Susan Davis', 'procurement@homecraft.com', '+1-800-555-0104', '300 Warehouse Way, Chicago, IL', 'TAX-US-664590'),
('51000000-0000-0000-0000-000000000005', 'BioBotanical Pure Goods', 'Vikram Malhotra', 'wholesale@biobotanical.com', '+1-800-555-0105', '12 Organic Lane, Boulder, CO', 'TAX-US-556781')
ON CONFLICT (email) DO NOTHING;

-- Seed Warehouses
INSERT INTO warehouses (warehouse_id, warehouse_code, name, contact_person, phone, email, address_line1, city, state_province, postal_code) VALUES
('52000000-0000-0000-0000-000000000001', 'WH-US-EAST', 'East Coast Distribution Hub', 'Mark Simmons', '+1-201-555-0110', 'wh-east@enterprise-store.com', '150 Logistics Center Blvd', 'Secaucus', 'NJ', '07094'),
('52000000-0000-0000-0000-000000000002', 'WH-US-WEST', 'West Coast Fulfillment Facility', 'Diana Ross', '+1-510-555-0120', 'wh-west@enterprise-store.com', '800 Harbor Gateway', 'Oakland', 'CA', '94607'),
('52000000-0000-0000-0000-000000000003', 'WH-US-CENTRAL', 'Midwest Regional Depot', 'Travis Scott', '+1-312-555-0130', 'wh-central@enterprise-store.com', '2200 Rail Yard Rd', 'Elwood', 'IL', '60421')
ON CONFLICT (warehouse_code) DO NOTHING;

-- ============================================================================
-- 5. SEED 30 PRODUCTS
-- ============================================================================

INSERT INTO products (product_id, sku, name, slug, brand_id, category_id, description, base_price, status, is_featured) VALUES
('60000000-0000-0000-0000-000000000001', 'PROD-ELEC-001', 'iPhone 16 Pro Max 256GB', 'iphone-16-pro-max-256gb', '50000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000011', 'Grade 5 Titanium design with 48MP fusion camera and A18 Pro chip', 1199.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000002', 'PROD-ELEC-002', 'Sony WH-1000XM5 Wireless Headphones', 'sony-wh-1000xm5-headphones', '50000000-0000-0000-0000-000000000002', '40000000-0000-0000-0000-000000000012', 'Industry leading active noise cancellation with 30-hour battery life', 398.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000003', 'PROD-ELEC-003', 'MacBook Pro 16-inch M3 Max', 'macbook-pro-16-m3-max', '50000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000001', 'High performance workstation laptop with Liquid Retina XDR screen', 3499.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000004', 'PROD-ELEC-004', 'AirPods Pro 2nd Gen USB-C', 'airpods-pro-2-usb-c', '50000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000012', 'Active noise cancelling wireless in-ear earbuds with MagSafe case', 249.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000005', 'PROD-FASH-005', 'Patagonia Nano Puff Jacket', 'patagonia-nano-puff-jacket', '50000000-0000-0000-0000-000000000003', '40000000-0000-0000-0000-000000000013', 'Warm, windproof, water-resistant outerwear insulated with 60-g PrimaLoft Gold', 239.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000006', 'PROD-FASH-006', 'Nike Dri-FIT Pro Fleece Hoodie', 'nike-dri-fit-pro-fleece-hoodie', '50000000-0000-0000-0000-000000000004', '40000000-0000-0000-0000-000000000002', 'Athletic pullover fleece hoodie designed for cool-weather training', 85.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000007', 'PROD-FASH-007', 'Patagonia Better Sweater 1/4 Zip', 'patagonia-better-sweater-quarter-zip', '50000000-0000-0000-0000-000000000003', '40000000-0000-0000-0000-000000000002', '100% recycled polyester fleece pullover dyed with a low-impact process', 139.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000008', 'PROD-FASH-008', 'Nike Pegasus 41 Running Shoes', 'nike-pegasus-41-running-shoes', '50000000-0000-0000-0000-000000000004', '40000000-0000-0000-0000-000000000004', 'Responsive road running shoes with ReactX foam cushioning', 140.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000009', 'PROD-HOME-009', 'KitchenAid Artisan 5-Quart Stand Mixer', 'kitchenaid-artisan-5qt-stand-mixer', '50000000-0000-0000-0000-000000000005', '40000000-0000-0000-0000-000000000003', 'Iconic tilt-head stand mixer with 10 speeds and stainless steel bowl', 449.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000010', 'PROD-HOME-010', 'Breville Barista Touch Espresso Machine', 'breville-barista-touch-espresso-machine', NULL, '40000000-0000-0000-0000-000000000014', 'Automated touchscreen bean-to-cup espresso machine with milk texturing', 999.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000011', 'PROD-HOME-011', 'Le Creuset Enameled Cast Iron Dutch Oven', 'le-creuset-dutch-oven-5-5-qt', NULL, '40000000-0000-0000-0000-000000000003', '5.5 Qt round French oven ideal for slow cooking and braising', 420.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000012', 'PROD-SPRT-012', 'Bowflex SelectTech 552 Adjustable Dumbbells', 'bowflex-selecttech-552-dumbbells', NULL, '40000000-0000-0000-0000-000000000004', 'Pair of rapid adjust dumbbells replacing 15 sets of weights', 429.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000013', 'PROD-SPRT-013', 'Manduka PRO Yoga Mat 6mm', 'manduka-pro-yoga-mat-6mm', NULL, '40000000-0000-0000-0000-000000000004', 'High-density closed-cell surface yoga mat offering unmatched joint support', 138.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000014', 'PROD-SPRT-014', 'Garmin Forerunner 965 GPS Watch', 'garmin-forerunner-965-watch', NULL, '40000000-0000-0000-0000-000000000004', 'Premium triathlon and running smartwatch with vibrant AMOLED display', 599.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000015', 'PROD-BEAU-015', 'Augustinus Bader The Rich Cream 50ml', 'augustinus-bader-the-rich-cream-50ml', NULL, '40000000-0000-0000-0000-000000000005', 'Award-winning cellular renewal daily moisturizer powered by TFC8', 290.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000016', 'PROD-BEAU-016', 'Dyson Airwrap Multi-Styler Complete Long', 'dyson-airwrap-multi-styler-long', NULL, '40000000-0000-0000-0000-000000000005', 'Engineered for multiple hair types with Coanda airflow technology', 599.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000017', 'PROD-BEAU-017', 'Maison Francis Kurkdjian Baccarat Rouge 540', 'baccarat-rouge-540-eau-de-parfum', NULL, '40000000-0000-0000-0000-000000000005', 'Luminous and intense amber floral woody fragrance 70ml', 325.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000018', 'PROD-BOOK-018', 'Designing Data-Intensive Applications', 'designing-data-intensive-applications', '50000000-0000-0000-0000-000000000006', '40000000-0000-0000-0000-000000000006', 'The definitive guide to distributed databases, storage, and reliability by Martin Kleppmann', 54.99, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000019', 'PROD-BOOK-019', 'Database Internals: A Deep Dive', 'database-internals-deep-dive', '50000000-0000-0000-0000-000000000006', '40000000-0000-0000-0000-000000000006', 'Comprehensive guide to distributed storage engines by Alex Petrov', 59.99, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000020', 'PROD-BOOK-020', 'Clean Code: Handbook of Agile Craftsmanship', 'clean-code-agile-software', '50000000-0000-0000-0000-000000000006', '40000000-0000-0000-0000-000000000006', 'Best practices and patterns for professional software engineering', 48.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000021', 'PROD-TOYS-021', 'LEGO Icons NASA Space Shuttle Discovery', 'lego-icons-space-shuttle-discovery', NULL, '40000000-0000-0000-0000-000000000007', '2,354 piece collectible model featuring opening payload bay and Hubble Telescope', 199.99, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000022', 'PROD-TOYS-022', 'Settlers of Catan 5th Edition Board Game', 'settlers-of-catan-board-game', NULL, '40000000-0000-0000-0000-000000000007', 'Classic civilization building strategy game for 3 to 4 players', 49.99, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000023', 'PROD-TOYS-023', 'Wingspan Strategy Board Game', 'wingspan-strategy-board-game', NULL, '40000000-0000-0000-0000-000000000007', 'Stonemaier games award-winning competitive bird-collection board game', 65.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000024', 'PROD-FOOD-024', 'Blue Bottle Coffee Bella Donovan Whole Bean 12oz', 'blue-bottle-coffee-bella-donovan-12oz', NULL, '40000000-0000-0000-0000-000000000008', 'Dark roast blend with tasting notes of raspberry, chocolate and molasses', 21.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000025', 'PROD-FOOD-025', 'Mariage Frères Marco Polo Tea 100g', 'mariage-freres-marco-polo-tea-100g', NULL, '40000000-0000-0000-0000-000000000008', 'Legendary French black tea infused with secret Tibetan floral notes', 34.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000026', 'PROD-FOOD-026', 'Giusti 3 Medaglie Balsamic Vinegar of Modena 250ml', 'giusti-balsamic-vinegar-modena-250ml', NULL, '40000000-0000-0000-0000-000000000008', 'Aged in antique French oak barrels with sweet fruity aroma', 42.50, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000027', 'PROD-ELEC-027', 'Apple iPad Air 13-inch M2', 'apple-ipad-air-13-inch-m2', '50000000-0000-0000-0000-000000000001', '40000000-0000-0000-0000-000000000001', 'Supercharged by M2 chip with stunning Liquid Retina display', 799.00, 'PUBLISHED', TRUE),
('60000000-0000-0000-0000-000000000028', 'PROD-HOME-028', 'Philips Hue White & Color Ambiance Starter Kit', 'philips-hue-starter-kit-4-pack', NULL, '40000000-0000-0000-0000-000000000003', 'Smart LED lighting system with Hue bridge and 4 smart bulbs', 199.99, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000029', 'PROD-SPRT-029', 'YETI Tundra 45 Hard Cooler', 'yeti-tundra-45-hard-cooler', NULL, '40000000-0000-0000-0000-000000000004', 'Legendary rotomolded indestructible outdoor adventure cooler', 325.00, 'PUBLISHED', FALSE),
('60000000-0000-0000-0000-000000000030', 'PROD-FASH-030', 'Ray-Ban Classic Wayfarer Polarized', 'ray-ban-classic-wayfarer-polarized', NULL, '40000000-0000-0000-0000-000000000002', 'Timeless black acetate frame with polarized green classic lenses', 211.00, 'PUBLISHED', FALSE)
ON CONFLICT (sku) DO NOTHING;

-- ============================================================================
-- 6. SEED PRODUCT VARIANTS, IMAGES & SUPPLIER PRODUCTS
-- ============================================================================

INSERT INTO product_variants (variant_id, product_id, sku, variant_name, price, compare_at_price, attributes) VALUES
('70000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'VAR-IPHONE16-TITANIUM-256', 'Natural Titanium / 256GB', 1199.00, 1299.00, '{"color": "Natural Titanium", "storage": "256GB"}'::jsonb),
('70000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000001', 'VAR-IPHONE16-BLACK-512', 'Black Titanium / 512GB', 1399.00, 1499.00, '{"color": "Black Titanium", "storage": "512GB"}'::jsonb),
('70000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000002', 'VAR-SONY-XM5-BLACK', 'Midnight Black', 398.00, 420.00, '{"color": "Midnight Black"}'::jsonb),
('70000000-0000-0000-0000-000000000004', '60000000-0000-0000-0000-000000000002', 'VAR-SONY-XM5-SILVER', 'Platinum Silver', 398.00, 420.00, '{"color": "Platinum Silver"}'::jsonb),
('70000000-0000-0000-0000-000000000005', '60000000-0000-0000-0000-000000000003', 'VAR-MBP16-SPACEBLACK', 'Space Black / 36GB / 1TB', 3499.00, 3699.00, '{"color": "Space Black", "ram": "36GB", "ssd": "1TB"}'::jsonb),
('70000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000004', 'VAR-AIRPODSPRO-WHITE', 'Gloss White', 249.00, 269.00, '{"color": "White"}'::jsonb),
('70000000-0000-0000-0000-000000000007', '60000000-0000-0000-0000-000000000005', 'VAR-PATAG-NANO-M-BLK', 'Medium / Black', 239.00, NULL, '{"color": "Black", "size": "M"}'::jsonb),
('70000000-0000-0000-0000-000000000008', '60000000-0000-0000-0000-000000000005', 'VAR-PATAG-NANO-L-BLU', 'Large / Forge Grey', 239.00, NULL, '{"color": "Forge Grey", "size": "L"}'::jsonb),
('70000000-0000-0000-0000-000000000009', '60000000-0000-0000-0000-000000000006', 'VAR-NIKE-HOOD-L-GREY', 'Large / Heather Grey', 85.00, 95.00, '{"color": "Heather Grey", "size": "L"}'::jsonb),
('70000000-0000-0000-0000-000000000010', '60000000-0000-0000-0000-000000000008', 'VAR-NIKE-PEG41-105-BLK', 'Size 10.5 / Black-Volt', 140.00, 150.00, '{"shoe_size": "10.5", "color": "Black/Volt"}'::jsonb),
('70000000-0000-0000-0000-000000000011', '60000000-0000-0000-0000-000000000009', 'VAR-KITCHEN-5QT-RED', 'Empire Red / 5-Qt', 449.00, 499.00, '{"color": "Empire Red", "capacity": "5-Quart"}'::jsonb),
('70000000-0000-0000-0000-000000000012', '60000000-0000-0000-0000-000000000010', 'VAR-BREVILLE-TOUCH-SS', 'Brushed Stainless Steel', 999.00, 1099.00, '{"color": "Stainless Steel"}'::jsonb),
('70000000-0000-0000-0000-000000000013', '60000000-0000-0000-0000-000000000012', 'VAR-BOWFLEX-552-PAIR', '552 Dumbbells Pair', 429.00, 499.00, '{"weight_range": "5-52.5 lbs"}'::jsonb),
('70000000-0000-0000-0000-000000000014', '60000000-0000-0000-0000-000000000014', 'VAR-GARMIN-FR965-BLK', 'Titanium Black Bezel', 599.00, NULL, '{"color": "Black"}'::jsonb),
('70000000-0000-0000-0000-000000000015', '60000000-0000-0000-0000-000000000018', 'VAR-BOOK-DDIA-HARD', 'Hardcover 1st Edition', 54.99, NULL, '{"format": "Hardcover"}'::jsonb),
('70000000-0000-0000-0000-000000000016', '60000000-0000-0000-0000-000000000021', 'VAR-LEGO-SHUTTLE-SET', 'Collector Box Set', 199.99, NULL, '{"pieces": 2354}'::jsonb),
('70000000-0000-0000-0000-000000000017', '60000000-0000-0000-0000-000000000024', 'VAR-BLUEBOTTLE-BELLA', '12oz Whole Bean', 21.00, NULL, '{"roast": "Dark", "weight": "12oz"}'::jsonb),
('70000000-0000-0000-0000-000000000018', '60000000-0000-0000-0000-000000000027', 'VAR-IPADAIR13-STARLIGHT', 'Starlight / 256GB / Wi-Fi', 799.00, 849.00, '{"color": "Starlight", "storage": "256GB"}'::jsonb)
ON CONFLICT (sku) DO NOTHING;

-- Seed Images
INSERT INTO product_images (product_id, image_url, alt_text, is_primary, display_order)
SELECT product_id, 
       'https://cdn.enterprise-store.com/images/products/' || slug || '-main.jpg',
       name || ' Hero Image',
       TRUE,
       0
FROM products;

-- Seed Supplier Product pricing & sourcing
INSERT INTO supplier_products (supplier_id, product_id, supplier_sku, purchase_price, lead_time_days) VALUES
('51000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000001', 'SUP-APPL-IP16', 890.00, 3),
('51000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000002', 'SUP-SONY-XM5', 260.00, 5),
('51000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000005', 'SUP-PAT-NANO', 140.00, 7),
('51000000-0000-0000-0000-000000000004', '60000000-0000-0000-0000-000000000009', 'SUP-KITCH-5QT', 290.00, 10),
('51000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000018', 'SUP-OREILLY-DDIA', 28.00, 4)
ON CONFLICT DO NOTHING;

-- ============================================================================
-- 7. SEED INVENTORY IN MULTIPLE WAREHOUSES
-- ============================================================================

INSERT INTO inventory (product_variant_id, warehouse_id, quantity_on_hand, quantity_reserved, reorder_point, reorder_quantity) VALUES
-- iPhone Titanium
('70000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000001', 85, 2, 20, 100),
('70000000-0000-0000-0000-000000000001', '52000000-0000-0000-0000-000000000002', 60, 0, 15, 80),
-- Sony XM5 Black
('70000000-0000-0000-0000-000000000003', '52000000-0000-0000-0000-000000000001', 120, 1, 25, 100),
('70000000-0000-0000-0000-000000000003', '52000000-0000-0000-0000-000000000003', 45, 0, 15, 50),
-- MacBook Pro
('70000000-0000-0000-0000-000000000005', '52000000-0000-0000-0000-000000000002', 30, 1, 10, 40),
-- AirPods Pro
('70000000-0000-0000-0000-000000000006', '52000000-0000-0000-0000-000000000001', 200, 3, 50, 150),
-- Patagonia Jacket
('70000000-0000-0000-0000-000000000007', '52000000-0000-0000-0000-000000000001', 50, 0, 15, 50),
-- Nike Pegasus
('70000000-0000-0000-0000-000000000010', '52000000-0000-0000-0000-000000000002', 75, 1, 20, 60),
-- KitchenAid Mixer
('70000000-0000-0000-0000-000000000011', '52000000-0000-0000-0000-000000000003', 40, 0, 10, 30),
-- Breville Touch
('70000000-0000-0000-0000-000000000012', '52000000-0000-0000-0000-000000000001', 18, 0, 5, 20),
-- Bowflex Dumbbells (Low stock scenario for testing alert views!)
('70000000-0000-0000-0000-000000000013', '52000000-0000-0000-0000-000000000003', 6, 0, 15, 25),
-- Garmin Watch
('70000000-0000-0000-0000-000000000014', '52000000-0000-0000-0000-000000000002', 35, 0, 10, 30),
-- DDIA Book
('70000000-0000-0000-0000-000000000015', '52000000-0000-0000-0000-000000000001', 300, 2, 50, 200),
-- LEGO Shuttle (Low stock)
('70000000-0000-0000-0000-000000000016', '52000000-0000-0000-0000-000000000001', 8, 0, 10, 20),
-- Blue Bottle Coffee
('70000000-0000-0000-0000-000000000017', '52000000-0000-0000-0000-000000000002', 150, 2, 30, 100),
-- iPad Air
('70000000-0000-0000-0000-000000000018', '52000000-0000-0000-0000-000000000001', 45, 0, 15, 40)
ON CONFLICT (product_variant_id, warehouse_id) DO NOTHING;

-- Initial Receipt Stock Transactions
INSERT INTO stock_transactions (
    inventory_id, product_variant_id, warehouse_id, transaction_type, 
    quantity_change, running_balance, reference_type, reference_id, notes, created_by
)
SELECT inventory_id, product_variant_id, warehouse_id, 'PURCHASE_RECEIPT',
       quantity_on_hand, quantity_on_hand, 'INITIAL_SEED', 'PO-SEED-2026', 
       'Initial inventory warehouse opening balance', 'SYSTEM'
FROM inventory;

-- ============================================================================
-- 8. SEED 10 COUPONS
-- ============================================================================

INSERT INTO coupons (coupon_id, code, description, discount_type, discount_value, min_order_amount, max_discount_amount, start_date, end_date, max_uses_total, max_uses_per_customer, is_active) VALUES
('80000000-0000-0000-0000-000000000001', 'WELCOME10', 'Welcome 10% off for new shoppers', 'PERCENTAGE', 10.00, 50.00, 50.00, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 5000, 1, TRUE),
('80000000-0000-0000-0000-000000000002', 'TECH20', '20% discount on consumer technology', 'PERCENTAGE', 20.00, 200.00, 100.00, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 1000, 1, TRUE),
('80000000-0000-0000-0000-000000000003', 'SUMMER50', '$50 off premium orders above $300', 'FIXED_AMOUNT', 50.00, 300.00, NULL, '2026-06-01 00:00:00+00', '2026-09-01 23:59:59+00', 500, 1, TRUE),
('80000000-0000-0000-0000-000000000004', 'VIPFREESHIP', 'Free standard shipping discount ($15 credit)', 'FIXED_AMOUNT', 15.00, 25.00, NULL, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 10000, 5, TRUE),
('80000000-0000-0000-0000-000000000005', 'FLASH15', '15% off flash sale on all catalog items', 'PERCENTAGE', 15.00, 40.00, 45.00, '2026-03-01 00:00:00+00', '2026-11-30 23:59:59+00', 2500, 2, TRUE),
('80000000-0000-0000-0000-000000000006', 'SAVE30', 'Fixed $30 discount for orders over $150', 'FIXED_AMOUNT', 30.00, 150.00, NULL, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 800, 1, TRUE),
('80000000-0000-0000-0000-000000000007', 'HOLIDAY25', 'Holiday blowout 25% discount', 'PERCENTAGE', 25.00, 100.00, 75.00, '2026-11-01 00:00:00+00', '2026-12-31 23:59:59+00', 3000, 1, TRUE),
('80000000-0000-0000-0000-000000000008', 'CYBERMONDAY', '20% off site-wide discount', 'PERCENTAGE', 20.00, 80.00, 60.00, '2026-11-20 00:00:00+00', '2026-12-05 23:59:59+00', 1500, 1, TRUE),
('80000000-0000-0000-0000-000000000009', 'SUPERDEAL', 'Instant $10 off quick purchase', 'FIXED_AMOUNT', 10.00, 30.00, NULL, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 500, 1, TRUE),
('80000000-0000-0000-0000-000000000010', 'MEGA100', '$100 off high-ticket hardware orders over $800', 'FIXED_AMOUNT', 100.00, 800.00, NULL, '2026-01-01 00:00:00+00', '2026-12-31 23:59:59+00', 200, 1, TRUE)
ON CONFLICT (code) DO NOTHING;

-- ============================================================================
-- 9. SEED 15 ORDERS, ORDER ITEMS, SHIPPING & PAYMENTS
-- ============================================================================

-- Order 1: Alexander Wright - iPhone 16 (Delivered)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, applied_coupon_id, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000001', 'ORD-20260215-000101', '30000000-0000-0000-0000-000000000001', 'DELIVERED', 1199.00, 50.00, 97.67, 0.00, 1246.67, '80000000-0000-0000-0000-000000000001',
 '{"recipient_name": "Alexander Wright", "street": "742 Evergreen Terrace", "city": "Springfield", "state": "OR", "postal_code": "97477"}'::jsonb,
 '{"recipient_name": "Alexander Wright", "street": "100 Financial Way", "city": "Portland", "state": "OR", "postal_code": "97201"}'::jsonb,
 '2026-02-15 10:14:00+00');

INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', 'iPhone 16 Pro Max 256GB', 'Natural Titanium / 256GB', 'VAR-IPHONE16-TITANIUM-256', 1199.00, 1, 1199.00);

INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, estimated_delivery_date, actual_delivery_date, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000001', 'FedEx Express', 'TRK-FEDEX-998811', 'Priority Overnight', '2026-02-17', '2026-02-17 14:30:00+00', 'DELIVERED', 0.00);

INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount, gateway_response) VALUES
('95000000-0000-0000-0000-000000000001', '90000000-0000-0000-0000-000000000001', 'STRIPE_SANDBOX', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998811', 'CAPTURED', 1246.67, '{"status": "succeeded", "charge_id": "ch_3N4y"}'::jsonb);

INSERT INTO payment_transactions (payment_id, action_type, amount, status, gateway_transaction_id) VALUES
('95000000-0000-0000-0000-000000000001', 'CAPTURE', 1246.67, 'SUCCESS', 'ch_3N4yAb2eZvKYlo2C1g998811');

INSERT INTO coupon_usage (coupon_id, customer_id, order_id, discount_applied) VALUES
('80000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', '90000000-0000-0000-0000-000000000001', 50.00);

-- Order 2: Sophia Chen - Sony XM5 & Patagonia (Delivered)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, applied_coupon_id, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000002', 'ORD-20260218-000102', '30000000-0000-0000-0000-000000000002', 'DELIVERED', 637.00, 50.00, 49.90, 0.00, 636.90, '80000000-0000-0000-0000-000000000003',
 '{"recipient_name": "Sophia Chen", "street": "55 Market Street", "city": "San Francisco", "state": "CA", "postal_code": "94105"}'::jsonb,
 '{"recipient_name": "Sophia Chen", "street": "55 Market Street", "city": "San Francisco", "state": "CA", "postal_code": "94105"}'::jsonb,
 '2026-02-18 14:22:00+00');

INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000002', '70000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000002', 'Sony WH-1000XM5 Wireless Headphones', 'Midnight Black', 'VAR-SONY-XM5-BLACK', 398.00, 1, 398.00),
('90000000-0000-0000-0000-000000000002', '70000000-0000-0000-0000-000000000007', '60000000-0000-0000-0000-000000000005', 'Patagonia Nano Puff Jacket', 'Medium / Black', 'VAR-PATAG-NANO-M-BLK', 239.00, 1, 239.00);

INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, estimated_delivery_date, actual_delivery_date, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000002', 'UPS', '1Z999AA10123456784', 'UPS Ground', '2026-02-21', '2026-02-20 16:15:00+00', 'DELIVERED', 0.00);

INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount) VALUES
('95000000-0000-0000-0000-000000000002', '90000000-0000-0000-0000-000000000002', 'APPLE_PAY', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998822', 'CAPTURED', 636.90);

-- Order 3: Marcus Vance - Books (Delivered)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000003', 'ORD-20260225-000103', '30000000-0000-0000-0000-000000000003', 'DELIVERED', 109.98, 0.00, 9.35, 0.00, 119.33,
 '{"recipient_name": "Marcus Vance", "street": "1280 Michigan Ave", "city": "Chicago", "state": "IL", "postal_code": "60605"}'::jsonb,
 '{"recipient_name": "Marcus Vance", "street": "1280 Michigan Ave", "city": "Chicago", "state": "IL", "postal_code": "60605"}'::jsonb,
 '2026-02-25 09:30:00+00');

INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000003', '70000000-0000-0000-0000-000000000015', '60000000-0000-0000-0000-000000000018', 'Designing Data-Intensive Applications', 'Hardcover 1st Edition', 'VAR-BOOK-DDIA-HARD', 54.99, 2, 109.98);

INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, estimated_delivery_date, actual_delivery_date, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000003', 'USPS', '9400100000000000000103', 'Priority Mail', '2026-02-28', '2026-02-27 11:20:00+00', 'DELIVERED', 0.00);

INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount) VALUES
('95000000-0000-0000-0000-000000000003', '90000000-0000-0000-0000-000000000003', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998833', 'CAPTURED', 119.33);

-- Order 4: Elena Rostova - MacBook Pro (Delivered)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, applied_coupon_id, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000004', 'ORD-20260302-000104', '30000000-0000-0000-0000-000000000004', 'DELIVERED', 3499.00, 100.00, 288.92, 0.00, 3687.92, '80000000-0000-0000-0000-000000000010',
 '{"recipient_name": "Elena Rostova", "street": "450 Lexington Ave", "city": "New York", "state": "NY", "postal_code": "10017"}'::jsonb,
 '{"recipient_name": "Elena Rostova", "street": "450 Lexington Ave", "city": "New York", "state": "NY", "postal_code": "10017"}'::jsonb,
 '2026-03-02 11:00:00+00');

INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000004', '70000000-0000-0000-0000-000000000005', '60000000-0000-0000-0000-000000000003', 'MacBook Pro 16-inch M3 Max', 'Space Black / 36GB / 1TB', 'VAR-MBP16-SPACEBLACK', 3499.00, 1, 3499.00);

INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, estimated_delivery_date, actual_delivery_date, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000004', 'FedEx Express', 'TRK-FEDEX-998844', 'FedEx 2Day', '2026-03-04', '2026-03-04 15:45:00+00', 'DELIVERED', 0.00);

INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount) VALUES
('95000000-0000-0000-0000-000000000004', '90000000-0000-0000-0000-000000000004', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998844', 'CAPTURED', 3687.92);

-- Order 5: David Kim - KitchenAid Stand Mixer (Delivered)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, applied_coupon_id, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000005', 'ORD-20260305-000105', '30000000-0000-0000-0000-000000000005', 'DELIVERED', 449.00, 30.00, 35.62, 0.00, 454.62, '80000000-0000-0000-0000-000000000006',
 '{"recipient_name": "David Kim", "street": "2100 Ross Ave", "city": "Dallas", "state": "TX", "postal_code": "75201"}'::jsonb,
 '{"recipient_name": "David Kim", "street": "2100 Ross Ave", "city": "Dallas", "state": "TX", "postal_code": "75201"}'::jsonb,
 '2026-03-05 16:30:00+00');

INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000005', '70000000-0000-0000-0000-000000000011', '60000000-0000-0000-0000-000000000009', 'KitchenAid Artisan 5-Quart Stand Mixer', 'Empire Red / 5-Qt', 'VAR-KITCHEN-5QT-RED', 449.00, 1, 449.00);

INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, estimated_delivery_date, actual_delivery_date, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000005', 'UPS', '1Z999AA10123456785', 'UPS Ground', '2026-03-09', '2026-03-08 14:00:00+00', 'DELIVERED', 0.00);

INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount) VALUES
('95000000-0000-0000-0000-000000000005', '90000000-0000-0000-0000-000000000005', 'PAYPAL', 'PAYPAL_MOCK', 'PAYPAL-TXN-998855', 'CAPTURED', 454.62);

-- Orders 6-15 (Various statuses: SHIPPED, PROCESSING, CONFIRMED, CANCELLED)
INSERT INTO orders (order_id, order_number, customer_id, order_status, subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, shipping_address_snapshot, billing_address_snapshot, placed_at) VALUES
('90000000-0000-0000-0000-000000000006', 'ORD-20260310-000106', '30000000-0000-0000-0000-000000000006', 'SHIPPED', 249.00, 0.00, 21.17, 0.00, 270.17,
 '{"recipient_name": "Olivia Martinez", "street": "801 Brickell Bay Dr", "city": "Miami", "state": "FL", "postal_code": "33131"}'::jsonb,
 '{"recipient_name": "Olivia Martinez", "street": "801 Brickell Bay Dr", "city": "Miami", "state": "FL", "postal_code": "33131"}'::jsonb,
 '2026-03-10 11:15:00+00'),

('90000000-0000-0000-0000-000000000007', 'ORD-20260312-000107', '30000000-0000-0000-0000-000000000007', 'SHIPPED', 599.00, 0.00, 50.92, 0.00, 649.92,
 '{"recipient_name": "James Wilson", "street": "1201 3rd Ave", "city": "Seattle", "state": "WA", "postal_code": "98101"}'::jsonb,
 '{"recipient_name": "James Wilson", "street": "1201 3rd Ave", "city": "Seattle", "state": "WA", "postal_code": "98101"}'::jsonb,
 '2026-03-12 14:00:00+00'),

('90000000-0000-0000-0000-000000000008', 'ORD-20260315-000108', '30000000-0000-0000-0000-000000000008', 'PROCESSING', 140.00, 0.00, 11.90, 0.00, 151.90,
 '{"recipient_name": "Emily Taylor", "street": "600 Congress Ave", "city": "Austin", "state": "TX", "postal_code": "78701"}'::jsonb,
 '{"recipient_name": "Emily Taylor", "street": "600 Congress Ave", "city": "Austin", "state": "TX", "postal_code": "78701"}'::jsonb,
 '2026-03-15 10:45:00+00'),

('90000000-0000-0000-0000-000000000009', 'ORD-20260318-000109', '30000000-0000-0000-0000-000000000009', 'PROCESSING', 999.00, 0.00, 84.92, 0.00, 1083.92,
 '{"recipient_name": "Lucas Garcia", "street": "1717 Arch Street", "city": "Philadelphia", "state": "PA", "postal_code": "19103"}'::jsonb,
 '{"recipient_name": "Lucas Garcia", "street": "1717 Arch Street", "city": "Philadelphia", "state": "PA", "postal_code": "19103"}'::jsonb,
 '2026-03-18 16:20:00+00'),

('90000000-0000-0000-0000-000000000010', 'ORD-20260320-000110', '30000000-0000-0000-0000-000000000010', 'CONFIRMED', 199.99, 10.00, 16.15, 0.00, 206.14,
 '{"recipient_name": "Isabella Moore", "street": "100 Federal Street", "city": "Boston", "state": "MA", "postal_code": "02110"}'::jsonb,
 '{"recipient_name": "Isabella Moore", "street": "100 Federal Street", "city": "Boston", "state": "MA", "postal_code": "02110"}'::jsonb,
 '2026-03-20 12:10:00+00'),

('90000000-0000-0000-0000-000000000011', 'ORD-20260322-000111', '30000000-0000-0000-0000-000000000011', 'CONFIRMED', 42.00, 0.00, 3.57, 15.00, 60.57,
 '{"recipient_name": "Benjamin Clark", "street": "1111 Lincoln Rd", "city": "Miami Beach", "state": "FL", "postal_code": "33139"}'::jsonb,
 '{"recipient_name": "Benjamin Clark", "street": "1111 Lincoln Rd", "city": "Miami Beach", "state": "FL", "postal_code": "33139"}'::jsonb,
 '2026-03-22 15:00:00+00'),

('90000000-0000-0000-0000-000000000012', 'ORD-20260325-000112', '30000000-0000-0000-0000-000000000012', 'PENDING', 799.00, 0.00, 67.92, 0.00, 866.92,
 '{"recipient_name": "Mia Anderson", "street": "700 17th Street", "city": "Denver", "state": "CO", "postal_code": "80202"}'::jsonb,
 '{"recipient_name": "Mia Anderson", "street": "700 17th Street", "city": "Denver", "state": "CO", "postal_code": "80202"}'::jsonb,
 '2026-03-25 18:00:00+00'),

('90000000-0000-0000-0000-000000000013', 'ORD-20260328-000113', '30000000-0000-0000-0000-000000000013', 'PENDING', 249.00, 0.00, 21.17, 0.00, 270.17,
 '{"recipient_name": "Henry Thomas", "street": "901 Main Street", "city": "Kansas City", "state": "MO", "postal_code": "64105"}'::jsonb,
 '{"recipient_name": "Henry Thomas", "street": "901 Main Street", "city": "Kansas City", "state": "MO", "postal_code": "64105"}'::jsonb,
 '2026-03-28 11:30:00+00'),

('90000000-0000-0000-0000-000000000014', 'ORD-20260401-000114', '30000000-0000-0000-0000-000000000014', 'CANCELLED', 429.00, 0.00, 36.47, 0.00, 465.47,
 '{"recipient_name": "Charlotte Jackson", "street": "200 South Biscayne Blvd", "city": "Miami", "state": "FL", "postal_code": "33131"}'::jsonb,
 '{"recipient_name": "Charlotte Jackson", "street": "200 South Biscayne Blvd", "city": "Miami", "state": "FL", "postal_code": "33131"}'::jsonb,
 '2026-04-01 08:45:00+00'),

('90000000-0000-0000-0000-000000000015', 'ORD-20260403-000115', '30000000-0000-0000-0000-000000000015', 'REFUNDED', 85.00, 0.00, 7.23, 15.00, 107.23,
 '{"recipient_name": "Liam White", "street": "191 Peachtree St NE", "city": "Atlanta", "state": "GA", "postal_code": "30303"}'::jsonb,
 '{"recipient_name": "Liam White", "street": "191 Peachtree St NE", "city": "Atlanta", "state": "GA", "postal_code": "30303"}'::jsonb,
 '2026-04-03 13:20:00+00');

-- Order Items for 6-15
INSERT INTO order_items (order_id, product_variant_id, product_id, product_name, variant_name, sku, unit_price, quantity, line_total) VALUES
('90000000-0000-0000-0000-000000000006', '70000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000004', 'AirPods Pro 2nd Gen USB-C', 'Gloss White', 'VAR-AIRPODSPRO-WHITE', 249.00, 1, 249.00),
('90000000-0000-0000-0000-000000000007', '70000000-0000-0000-0000-000000000014', '60000000-0000-0000-0000-000000000014', 'Garmin Forerunner 965 GPS Watch', 'Titanium Black Bezel', 'VAR-GARMIN-FR965-BLK', 599.00, 1, 599.00),
('90000000-0000-0000-0000-000000000008', '70000000-0000-0000-0000-000000000010', '60000000-0000-0000-0000-000000000008', 'Nike Pegasus 41 Running Shoes', 'Size 10.5 / Black-Volt', 'VAR-NIKE-PEG41-105-BLK', 140.00, 1, 140.00),
('90000000-0000-0000-0000-000000000009', '70000000-0000-0000-0000-000000000012', '60000000-0000-0000-0000-000000000010', 'Breville Barista Touch Espresso Machine', 'Brushed Stainless Steel', 'VAR-BREVILLE-TOUCH-SS', 999.00, 1, 999.00),
('90000000-0000-0000-0000-000000000010', '70000000-0000-0000-0000-000000000016', '60000000-0000-0000-0000-000000000021', 'LEGO Icons NASA Space Shuttle Discovery', 'Collector Box Set', 'VAR-LEGO-SHUTTLE-SET', 199.99, 1, 199.99),
('90000000-0000-0000-0000-000000000011', '70000000-0000-0000-0000-000000000017', '60000000-0000-0000-0000-000000000024', 'Blue Bottle Coffee Bella Donovan Whole Bean 12oz', '12oz Whole Bean', 'VAR-BLUEBOTTLE-BELLA', 21.00, 2, 42.00),
('90000000-0000-0000-0000-000000000012', '70000000-0000-0000-0000-000000000018', '60000000-0000-0000-0000-000000000027', 'Apple iPad Air 13-inch M2', 'Starlight / 256GB / Wi-Fi', 'VAR-IPADAIR13-STARLIGHT', 799.00, 1, 799.00),
('90000000-0000-0000-0000-000000000013', '70000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000004', 'AirPods Pro 2nd Gen USB-C', 'Gloss White', 'VAR-AIRPODSPRO-WHITE', 249.00, 1, 249.00),
('90000000-0000-0000-0000-000000000014', '70000000-0000-0000-0000-000000000013', '60000000-0000-0000-0000-000000000012', 'Bowflex SelectTech 552 Adjustable Dumbbells', '552 Dumbbells Pair', 'VAR-BOWFLEX-552-PAIR', 429.00, 1, 429.00),
('90000000-0000-0000-0000-000000000015', '70000000-0000-0000-0000-000000000009', '60000000-0000-0000-0000-000000000006', 'Nike Dri-FIT Pro Fleece Hoodie', 'Large / Heather Grey', 'VAR-NIKE-HOOD-L-GREY', 85.00, 1, 85.00);

-- Shipping Details for 6-15
INSERT INTO shipping_details (order_id, carrier_name, tracking_number, shipping_method, shipping_status, shipping_cost) VALUES
('90000000-0000-0000-0000-000000000006', 'UPS', '1Z999AA10123456786', 'Ground', 'IN_TRANSIT', 0.00),
('90000000-0000-0000-0000-000000000007', 'FedEx', 'TRK-FEDEX-998877', '2Day', 'IN_TRANSIT', 0.00),
('90000000-0000-0000-0000-000000000008', 'USPS', '9400100000000000000108', 'Priority Mail', 'DISPATCHED', 0.00),
('90000000-0000-0000-0000-000000000009', 'FedEx', 'TRK-FEDEX-998899', 'Ground', 'PENDING', 0.00),
('90000000-0000-0000-0000-000000000010', 'UPS', '1Z999AA10123456789', 'Ground', 'PENDING', 0.00),
('90000000-0000-0000-0000-000000000011', 'USPS', '9400100000000000000111', 'First Class', 'PENDING', 15.00),
('90000000-0000-0000-0000-000000000012', 'FedEx', 'TRK-FEDEX-998812', 'Standard', 'PENDING', 0.00),
('90000000-0000-0000-0000-000000000013', 'UPS', '1Z999AA10123456793', 'Ground', 'PENDING', 0.00),
('90000000-0000-0000-0000-000000000014', 'DHL', 'DHL-998814', 'Express', 'FAILED', 0.00),
('90000000-0000-0000-0000-000000000015', 'USPS', '9400100000000000000115', 'Priority Mail', 'RETURNED', 15.00);

-- Payments for 6-15
INSERT INTO payments (payment_id, order_id, payment_method, gateway_provider, transaction_reference, payment_status, amount) VALUES
('95000000-0000-0000-0000-000000000006', '90000000-0000-0000-0000-000000000006', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998866', 'CAPTURED', 270.17),
('95000000-0000-0000-0000-000000000007', '90000000-0000-0000-0000-000000000007', 'APPLE_PAY', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998877', 'CAPTURED', 649.92),
('95000000-0000-0000-0000-000000000008', '90000000-0000-0000-0000-000000000008', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998888', 'CAPTURED', 151.90),
('95000000-0000-0000-0000-000000000009', '90000000-0000-0000-0000-000000000009', 'PAYPAL', 'PAYPAL_MOCK', 'PAYPAL-TXN-998899', 'CAPTURED', 1083.92),
('95000000-0000-0000-0000-000000000010', '90000000-0000-0000-0000-000000000010', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998810', 'CAPTURED', 206.14),
('95000000-0000-0000-0000-000000000011', '90000000-0000-0000-0000-000000000011', 'DEBIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998811b', 'CAPTURED', 60.57),
('95000000-0000-0000-0000-000000000015', '90000000-0000-0000-0000-000000000015', 'CREDIT_CARD', 'STRIPE_SANDBOX', 'ch_3N4yAb2eZvKYlo2C1g998815', 'REFUNDED', 107.23);

-- Seed Refunds for Order 15
INSERT INTO refunds (refund_id, payment_id, order_id, refund_reference, amount, reason, status, processed_at) VALUES
('96000000-0000-0000-0000-000000000001', '95000000-0000-0000-0000-000000000015', '90000000-0000-0000-0000-000000000015', 'REF-20260405-001', 107.23, 'Item returned in unworn condition by customer', 'PROCESSED', '2026-04-05 15:00:00+00');

-- ============================================================================
-- 10. SEED PRODUCT REVIEWS & RESPONSES
-- ============================================================================

INSERT INTO reviews (review_id, product_id, customer_id, rating, headline, comment, is_verified_purchase, status, helpful_votes) VALUES
('97000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 5, 'Exceptional camera and battery efficiency', 'The 48MP macro zoom and natural titanium build feel incredible in hand. Best iPhone in years.', TRUE, 'APPROVED', 24),
('97000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 5, 'Best ANC headphones on long-haul flights', 'Silences jet engine drone completely. Earcups are velvety soft and comfortable for 8+ hour sessions.', TRUE, 'APPROVED', 19),
('97000000-0000-0000-0000-000000000003', '60000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000004', 5, 'Unbelievable compilation speed for engineers', 'Docker builds and Rust compiles complete in a fraction of the time. The 16-inch screen is glorious.', TRUE, 'APPROVED', 42),
('97000000-0000-0000-0000-000000000004', '60000000-0000-0000-0000-000000000009', '30000000-0000-0000-0000-000000000005', 5, 'Kitchen classic that will last decades', 'Kneads heavy sourdough effortlessly. The Empire Red finish looks stunning on the quartz countertop.', TRUE, 'APPROVED', 15),
('97000000-0000-0000-0000-000000000005', '60000000-0000-0000-0000-000000000018', '30000000-0000-0000-0000-000000000003', 5, 'Must read bible for data architects', 'Martin Kleppmann explains replication, partitioning, and consensus with supreme clarity.', TRUE, 'APPROVED', 65),
('97000000-0000-0000-0000-000000000006', '60000000-0000-0000-0000-000000000005', '30000000-0000-0000-0000-000000000006', 4, 'Very warm yet lightweight', 'Compresses into its own pocket. Fits slightly trim across the shoulders so size up if layering.', FALSE, 'APPROVED', 8)
ON CONFLICT (product_id, customer_id) DO NOTHING;

INSERT INTO review_responses (review_id, responder_type, responder_id, response_text) VALUES
('97000000-0000-0000-0000-000000000004', 'ADMIN', 'admin_sarah', 'Thank you for your review David! We are thrilled that your KitchenAid is elevating your artisanal baking.')
ON CONFLICT (review_id) DO NOTHING;

-- ============================================================================
-- 11. SEED ACTIVE CARTS & WISHLISTS
-- ============================================================================

INSERT INTO shopping_carts (cart_id, customer_id, status) VALUES
('98000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000016', 'ACTIVE'),
('98000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000017', 'ACTIVE')
ON CONFLICT DO NOTHING;

INSERT INTO cart_items (cart_id, product_variant_id, quantity, unit_price_snapshot) VALUES
('98000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000003', 1, 398.00),
('98000000-0000-0000-0000-000000000001', '70000000-0000-0000-0000-000000000015', 1, 54.99),
('98000000-0000-0000-0000-000000000002', '70000000-0000-0000-0000-000000000016', 1, 199.99)
ON CONFLICT (cart_id, product_variant_id) DO NOTHING;

INSERT INTO wishlists (wishlist_id, customer_id, name, is_public) VALUES
('99000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000001', 'Tech Gear Wishlist', TRUE),
('99000000-0000-0000-0000-000000000002', '30000000-0000-0000-0000-000000000002', 'Outdoor Adventures', FALSE)
ON CONFLICT DO NOTHING;

INSERT INTO wishlist_items (wishlist_id, product_id, priority, notes) VALUES
('99000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000003', 'HIGH', 'Waiting for Black Friday sale'),
('99000000-0000-0000-0000-000000000001', '60000000-0000-0000-0000-000000000014', 'MEDIUM', 'Gift idea for marathon training'),
('99000000-0000-0000-0000-000000000002', '60000000-0000-0000-0000-000000000029', 'HIGH', 'Summer camping trip')
ON CONFLICT (wishlist_id, product_id) DO NOTHING;

COMMIT;
