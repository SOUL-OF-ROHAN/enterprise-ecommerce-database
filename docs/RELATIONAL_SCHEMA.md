# Enterprise E-Commerce Relational Schema & Normalization Analysis

## 1. Relational Schema Representation

The schema follows standard database notations: **Primary Keys** are denoted with `[PK]`, **Foreign Keys** with `[FK]`, and **Unique constraints** with `[UQ]`.

```text
CUSTOMERS (
    customer_id [PK], email [UQ], first_name, last_name, phone, status, 
    created_at, updated_at
)

CUSTOMER_PROFILES (
    profile_id [PK], customer_id [FK, UQ], date_of_birth, gender, avatar_url, 
    preferences, loyalty_points, created_at, updated_at
)

CUSTOMER_ADDRESSES (
    address_id [PK], customer_id [FK], address_type, is_default, recipient_name, 
    phone, street_line1, street_line2, city, state_province, postal_code, 
    country_code, created_at, updated_at
)

CUSTOMER_AUTHENTICATIONS (
    auth_id [PK], customer_id [FK, UQ], password_hash, password_salt, last_login_at, 
    failed_login_attempts, is_locked, email_verified, created_at, updated_at
)

CATEGORIES (
    category_id [PK], parent_id [FK], name, slug [UQ], description, is_active, 
    created_at, updated_at
)

BRANDS (
    brand_id [PK], name [UQ], slug [UQ], description, logo_url, website, is_active, 
    created_at, updated_at
)

PRODUCTS (
    product_id [PK], sku [UQ], name, slug [UQ], brand_id [FK], category_id [FK], 
    description, base_price, status, is_featured, average_rating, rating_count, 
    created_at, updated_at
)

PRODUCT_VARIANTS (
    variant_id [PK], product_id [FK], sku [UQ], variant_name, price, compare_at_price, 
    attributes, weight_kg, is_active, created_at, updated_at
)

PRODUCT_IMAGES (
    image_id [PK], product_id [FK], variant_id [FK], image_url, alt_text, 
    is_primary, display_order, created_at
)

WAREHOUSES (
    warehouse_id [PK], warehouse_code [UQ], name, contact_person, phone, email, 
    address_line1, city, state_province, postal_code, country_code, is_active, 
    created_at, updated_at
)

INVENTORY (
    inventory_id [PK], product_variant_id [FK], warehouse_id [FK], quantity_on_hand, 
    quantity_reserved, reorder_point, reorder_quantity, created_at, updated_at
    UNIQUE (product_variant_id, warehouse_id)
)

STOCK_TRANSACTIONS (
    transaction_id [PK], inventory_id [FK], product_variant_id [FK], warehouse_id [FK], 
    transaction_type, quantity_change, running_balance, reference_type, 
    reference_id, notes, created_by, created_at
)

ORDERS (
    order_id [PK], order_number [UQ], customer_id [FK], order_status, currency, 
    subtotal_amount, discount_amount, tax_amount, shipping_fee, total_amount, 
    applied_coupon_id [FK], shipping_address_snapshot, billing_address_snapshot, 
    customer_notes, internal_notes, placed_at, cancelled_at, cancellation_reason, 
    created_at, updated_at
)

ORDER_ITEMS (
    order_item_id [PK], order_id [FK], product_variant_id [FK], product_id [FK], 
    product_name, variant_name, sku, unit_price, quantity, line_total, created_at
)

PAYMENTS (
    payment_id [PK], order_id [FK], payment_method, gateway_provider, 
    transaction_reference [UQ], payment_status, currency, amount, gateway_response, 
    idempotency_key [UQ], created_at, updated_at
)

COUPONS (
    coupon_id [PK], code [UQ], description, discount_type, discount_value, 
    min_order_amount, max_discount_amount, start_date, end_date, max_uses_total, 
    current_uses_count, max_uses_per_customer, is_active, created_at, updated_at
)

COUPON_USAGE (
    usage_id [PK], coupon_id [FK], customer_id [FK], order_id [FK, UQ], 
    discount_applied, used_at
)

REVIEWS (
    review_id [PK], product_id [FK], customer_id [FK], order_item_id [FK], rating, 
    headline, comment, is_verified_purchase, status, helpful_votes, created_at, updated_at
    UNIQUE (product_id, customer_id)
)
```

---

## 2. Normalization Analysis (1NF through 3NF)

### First Normal Form (1NF) Compliance
A relation is in 1NF if and only if all underlying domains contain only atomic (indivisible) values, and there are no repeating groups or arrays stored as pseudo-columns.
1. **Atomicity**: Customer names are separated into `first_name` and `last_name`. Addresses are broken down into `street_line1`, `city`, `state_province`, `postal_code`, and `country_code`.
2. **Elimination of Repeating Groups**:
   - Instead of storing multiple delivery addresses in columns like `address_1`, `address_2`, `address_3`, they are factored out into the child relation `customer_addresses` with a foreign key to `customers`.
   - Instead of storing order lines as embedded arrays, line items are normalized into `order_items`.

### Second Normal Form (2NF) Compliance
A relation is in 2NF if it is in 1NF and every non-prime attribute is fully functionally dependent on the entire candidate key (no partial dependencies).
1. **Composite Key Relations**:
   - `supplier_products` has the composite primary key `(supplier_id, product_id)`. The non-key attributes `supplier_sku`, `purchase_price`, and `lead_time_days` depend strictly on both the supplier AND the product. A supplier price cannot exist without both.
   - `inventory` has unique candidate key `(product_variant_id, warehouse_id)`. The quantity fields depend completely on both dimensions—stock level is undefined without specifying both which product variant and which warehouse facility.
   - `role_permissions` and `admin_role_assignments` pure junction tables have no non-key attributes other than their composite key and assignment timestamps.
2. In all single-column primary key tables (`customers`, `products`, `orders`), partial dependency is mathematically impossible because the primary key consists of a single attribute.

### Third Normal Form (3NF) Compliance
A relation is in 3NF if it is in 2NF and no non-prime attribute is transitively dependent on the primary key ($X \to Y$ and $Y \to Z$ where $Z$ is a non-prime attribute).
1. **Decoupling Brand and Category from Products**:
   - `products` stores `brand_id` and `category_id`. Brand metadata (e.g., brand website, logo, description) is not stored on `products`. Storing brand website on `products` would create the transitive dependency: $\text{product\_id} \to \text{brand\_id} \to \text{website}$. This is eliminated by normalizing brands into `brands`.
2. **Decoupling Authentication and Security**:
   - Sensitive credentials (`password_hash`, `password_salt`, `failed_login_attempts`) are segregated into `customer_authentications`. General customer profile lookups do not load authentication state into memory.
3. **Decoupling Shipping Carrier from Orders**:
   - Orders store shipping manifests in `shipping_details`, preventing transitive tracking dependencies on the core order transaction.

---

## 3. Strategic Denormalization & Immutability Justification

In enterprise e-commerce systems, pure theoretical normalization can lead to catastrophic business errors and data loss if applied without domain understanding. We deliberately implement **controlled historical immutability** and **performance caching**:

### A. Price and Product Name Snapshotting in `order_items`
- **Issue**: If `order_items` only stored `product_variant_id` and referenced `product_variants.price`, then whenever a merchant updates a price next quarter (e.g., from $100 to $120), historical orders placed months ago would retroactively compute inflated order subtotals, falsifying company accounting and tax audits.
- **Solution**: `order_items` explicitly records `unit_price`, `product_name`, and `sku` at the exact millisecond of purchase. Even if a product is subsequently deleted or renamed in the catalog, historical receipts remain invariant and legally compliant.

### B. Address Freezing in `orders` (`shipping_address_snapshot`)
- **Issue**: Customers frequently relocate and update their addresses in `customer_addresses`. If orders merely held a foreign key `address_id`, past delivered orders would point to the customer's new address, violating delivery audit trails and sales tax jurisdiction proofs.
- **Solution**: The complete address object is frozen into `shipping_address_snapshot` and `billing_address_snapshot` as JSONB upon checkout.

### C. Trigger-Maintained Aggregates (`average_rating`, `rating_count`)
- **Issue**: Calculating `AVG(rating)` across millions of reviews on every catalog browsing query causes high CPU and memory exhaustion.
- **Solution**: `products.average_rating` and `products.rating_count` are cached directly on `products` and refreshed via trigger `trg_sync_review_aggregates` only when a review is approved, modified, or removed.
