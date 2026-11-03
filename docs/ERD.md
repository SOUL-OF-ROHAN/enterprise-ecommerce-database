# Enterprise E-Commerce Entity Relationship Diagram (ERD) & Data Dictionary

## 1. High-Level Entity Relationship Diagram (Mermaid)

```mermaid
erDiagram
    CUSTOMERS ||--o| CUSTOMER_PROFILES : "has"
    CUSTOMERS ||--o| CUSTOMER_AUTHENTICATIONS : "authenticates via"
    CUSTOMERS ||--o{ CUSTOMER_ADDRESSES : "maintains"
    CUSTOMERS ||--o{ CUSTOMER_ROLE_ASSIGNMENTS : "assigned"
    CUSTOMER_ROLES ||--o{ CUSTOMER_ROLE_ASSIGNMENTS : "grants"
    CUSTOMERS ||--o{ ORDERS : "places"
    CUSTOMERS ||--o{ SHOPPING_CARTS : "owns"
    CUSTOMERS ||--o{ WISHLISTS : "saves"
    CUSTOMERS ||--o{ REVIEWS : "writes"
    CUSTOMERS ||--o{ COUPON_USAGE : "redeems"

    CATEGORIES ||--o{ CATEGORIES : "subcategories"
    CATEGORIES ||--o{ PRODUCTS : "classifies"
    BRANDS ||--o{ PRODUCTS : "manufactures"
    PRODUCTS ||--|{ PRODUCT_VARIANTS : "offers"
    PRODUCTS ||--o{ PRODUCT_IMAGES : "displays"
    PRODUCT_VARIANTS ||--o{ PRODUCT_IMAGES : "visualizes"
    
    PRODUCT_VARIANTS ||--o{ INVENTORY : "stocked in"
    WAREHOUSES ||--o{ INVENTORY : "houses"
    INVENTORY ||--o{ STOCK_TRANSACTIONS : "audits"
    INVENTORY ||--o{ STOCK_ADJUSTMENTS : "reconciles"
    SUPPLIERS ||--o{ SUPPLIER_PRODUCTS : "supplies"
    PRODUCTS ||--o{ SUPPLIER_PRODUCTS : "sourced from"

    SHOPPING_CARTS ||--o{ CART_ITEMS : "contains"
    PRODUCT_VARIANTS ||--o{ CART_ITEMS : "added as"

    ORDERS ||--|{ ORDER_ITEMS : "consists of"
    ORDERS ||--|| SHIPPING_DETAILS : "dispatched via"
    ORDERS ||--o{ ORDER_STATUS_HISTORY : "tracks"
    ORDERS ||--o{ PAYMENTS : "billed through"
    ORDERS ||--o| COUPON_USAGE : "records"
    COUPONS ||--o{ COUPON_USAGE : "applies"
    COUPONS ||--o{ ORDERS : "discounts"

    PRODUCT_VARIANTS ||--o{ ORDER_ITEMS : "ordered"
    PRODUCTS ||--o{ ORDER_ITEMS : "catalog item"

    PAYMENTS ||--o{ PAYMENT_TRANSACTIONS : "logs"
    PAYMENTS ||--o{ REFUNDS : "reimburses"
    ORDERS ||--o{ REFUNDS : "order refund"

    REVIEWS ||--o| REVIEW_RESPONSES : "replies to"
    ORDER_ITEMS ||--o| REVIEWS : "verifies"
    PRODUCTS ||--o{ REVIEWS : "evaluated in"

    WISHLISTS ||--o{ WISHLIST_ITEMS : "holds"
    PRODUCTS ||--o{ WISHLIST_ITEMS : "wished for"

    ADMINISTRATORS ||--o{ ADMIN_ROLE_ASSIGNMENTS : "assigned"
    ROLES ||--o{ ADMIN_ROLE_ASSIGNMENTS : "grants"
    ROLES ||--o{ ROLE_PERMISSIONS : "contains"
    PERMISSIONS ||--o{ ROLE_PERMISSIONS : "defines"
```

---

## 2. Comprehensive Data Dictionary & Schema Specification

### Module 1: Customer Management

| Table | Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- | :--- |
| `customers` | `customer_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique customer identifier |
| | `email` | VARCHAR(255) | UNIQUE, NOT NULL, CHECK (regex) | Verified email address |
| | `first_name` | VARCHAR(100) | NOT NULL | Customer first name |
| | `last_name` | VARCHAR(100) | NOT NULL | Customer last/surname |
| | `phone` | VARCHAR(25) | NULL | Primary contact phone number |
| | `status` | `customer_status_enum` | NOT NULL, DEFAULT `'ACTIVE'` | Account status (ACTIVE, SUSPENDED, DELETED) |
| | `created_at` | TIMESTAMPTZ | NOT NULL, DEFAULT `CURRENT_TIMESTAMP` | Registration timestamp |
| | `updated_at` | TIMESTAMPTZ | NOT NULL, DEFAULT `CURRENT_TIMESTAMP` | Last profile update timestamp |
| `customer_profiles` | `profile_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique profile record ID |
| | `customer_id` | UUID | UNIQUE, FK -> `customers(customer_id)` ON DELETE CASCADE | 1:1 link to parent customer |
| | `date_of_birth` | DATE | NULL, CHECK (`<= CURRENT_DATE`) | Customer birth date |
| | `gender` | VARCHAR(20) | NULL | Gender identity |
| | `avatar_url` | TEXT | NULL | Profile image URL |
| | `preferences` | JSONB | NOT NULL, DEFAULT `'{}'` | UI preferences, language, notifications |
| | `loyalty_points` | INT | NOT NULL, DEFAULT `0`, CHECK (`>= 0`) | Accumulated rewards balance |
| `customer_addresses` | `address_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique address ID |
| | `customer_id` | UUID | FK -> `customers(customer_id)` ON DELETE CASCADE | Associated customer |
| | `address_type` | `address_type_enum` | NOT NULL, DEFAULT `'SHIPPING'` | SHIPPING, BILLING, BOTH |
| | `is_default` | BOOLEAN | NOT NULL, DEFAULT `FALSE` | Indicates default shipping/billing destination |
| | `recipient_name`| VARCHAR(150) | NOT NULL | Name of recipient receiving packages |
| | `street_line1` | VARCHAR(255) | NOT NULL | Primary street address |
| | `street_line2` | VARCHAR(255) | NULL | Suite, apartment, unit, building |
| | `city` | VARCHAR(100) | NOT NULL | Municipality / city |
| | `state_province`| VARCHAR(100) | NOT NULL | State, territory, or province |
| | `postal_code` | VARCHAR(20) | NOT NULL | Postal or ZIP code |
| | `country_code` | VARCHAR(2) | NOT NULL, DEFAULT `'US'` | ISO 3166-1 alpha-2 country code |
| `customer_authentications`| `auth_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Auth record ID |
| | `customer_id` | UUID | UNIQUE, FK -> `customers(customer_id)` ON DELETE CASCADE | Associated customer |
| | `password_hash` | VARCHAR(255) | NOT NULL | Cryptographic Argon2/Bcrypt hash |
| | `password_salt` | VARCHAR(100) | NOT NULL | Cryptographic salt |
| | `failed_login_attempts`| INT | NOT NULL, DEFAULT `0`, CHECK (`>= 0`) | Rate-limiting lockout counter |
| | `is_locked` | BOOLEAN | NOT NULL, DEFAULT `FALSE` | Security lockout status |

---

### Module 2: Product Catalog & Taxonomy

| Table | Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- | :--- |
| `categories` | `category_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique category identifier |
| | `parent_id` | UUID | NULL, FK -> `categories(category_id)` ON DELETE SET NULL | Adjacency list hierarchy |
| | `name` | VARCHAR(100) | NOT NULL | Category display name |
| | `slug` | VARCHAR(120) | UNIQUE, NOT NULL | URL-friendly unique slug |
| `brands` | `brand_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Brand identifier |
| | `name` | VARCHAR(100) | UNIQUE, NOT NULL | Brand business name |
| | `slug` | VARCHAR(120) | UNIQUE, NOT NULL | Brand web slug |
| `products` | `product_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique product master ID |
| | `sku` | VARCHAR(64) | UNIQUE, NOT NULL | Master Stock Keeping Unit |
| | `name` | VARCHAR(255) | NOT NULL | Marketing product title |
| | `slug` | VARCHAR(280) | UNIQUE, NOT NULL | SEO URL slug |
| | `brand_id` | UUID | NULL, FK -> `brands(brand_id)` ON DELETE SET NULL | Brand association |
| | `category_id` | UUID | NOT NULL, FK -> `categories(category_id)` ON DELETE RESTRICT | Primary category |
| | `base_price` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | Base MSRP pricing |
| | `status` | `product_status_enum` | NOT NULL, DEFAULT `'PUBLISHED'` | DRAFT, PUBLISHED, ARCHIVED |
| | `average_rating`| NUMERIC(3,2) | NOT NULL, DEFAULT `0.00`, CHECK (`0.00-5.00`)| Cached rating recalculated by trigger |
| `product_variants` | `variant_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Variant SKU ID |
| | `product_id` | UUID | NOT NULL, FK -> `products(product_id)` ON DELETE CASCADE | Parent product |
| | `sku` | VARCHAR(64) | UNIQUE, NOT NULL | Specific item barcode / SKU |
| | `variant_name` | VARCHAR(150) | NOT NULL | e.g. "Space Black / 1TB / Large" |
| | `price` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | Active selling price |
| | `attributes` | JSONB | NOT NULL, DEFAULT `'{}'` | Key-value attributes (color, size, RAM) |

---

### Module 3: Inventory & Warehouse Logistics

| Table | Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- | :--- |
| `warehouses` | `warehouse_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique facility identifier |
| | `warehouse_code`| VARCHAR(32) | UNIQUE, NOT NULL | Facility code (e.g. WH-US-EAST) |
| | `name` | VARCHAR(150) | NOT NULL | Warehouse facility name |
| `inventory` | `inventory_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Stock balance record ID |
| | `product_variant_id`| UUID | FK -> `product_variants(variant_id)` ON DELETE RESTRICT | Tracked product SKU |
| | `warehouse_id` | UUID | FK -> `warehouses(warehouse_id)` ON DELETE RESTRICT | Facility holding physical stock |
| | `quantity_on_hand` | INT | NOT NULL, DEFAULT `0`, CHECK (`>= 0`) | Physical stock count |
| | `quantity_reserved`| INT | NOT NULL, DEFAULT `0`, CHECK (`>= 0`) | Reserved for unfulfilled checkout orders |
| | `reorder_point`| INT | NOT NULL, DEFAULT `10`, CHECK (`>= 0`) | Low-stock automated trigger threshold |
| | | | UNIQUE(`product_variant_id`, `warehouse_id`) | Strict compound uniqueness |
| | | | CHECK (`quantity_reserved <= quantity_on_hand`) | Over-allocation prevention |
| `stock_transactions`| `transaction_id`| UUID | PK, DEFAULT `gen_random_uuid()` | Immutable ledger entry |
| | `transaction_type` | `stock_transaction_type_enum` | NOT NULL | PURCHASE_RECEIPT, ORDER_RESERVATION, etc.|
| | `quantity_change` | INT | NOT NULL | Signed delta (+/-) |
| | `running_balance` | INT | NOT NULL, CHECK (`>= 0`) | Post-transaction verified balance |

---

### Module 5 & 6: Orders & Payment Transactions

| Table | Column | Type | Constraints | Description |
| :--- | :--- | :--- | :--- | :--- |
| `orders` | `order_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Internal order surrogate key |
| | `order_number` | VARCHAR(32) | UNIQUE, NOT NULL | Business order number (ORD-YYYYMMDD-XXXXXX) |
| | `customer_id` | UUID | FK -> `customers(customer_id)` ON DELETE RESTRICT | Buyer ID |
| | `order_status` | `order_status_enum` | NOT NULL, DEFAULT `'PENDING'` | PENDING, CONFIRMED, SHIPPED, DELIVERED |
| | `subtotal_amount` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | Pre-tax item total |
| | `discount_amount` | NUMERIC(12,2) | NOT NULL, DEFAULT `0.00` | Applied promotion deductions |
| | `tax_amount` | NUMERIC(12,2) | NOT NULL, DEFAULT `0.00` | Calculated state/local sales tax |
| | `shipping_fee` | NUMERIC(12,2) | NOT NULL, DEFAULT `0.00` | Carrier freight fee |
| | `total_amount` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | Net settlement amount |
| | `shipping_address_snapshot`| JSONB | NOT NULL | Frozen immutable address at purchase time |
| `order_items` | `order_item_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Line item surrogate ID |
| | `order_id` | UUID | FK -> `orders(order_id)` ON DELETE CASCADE | Parent order |
| | `product_variant_id`| UUID | FK -> `product_variants(variant_id)` ON DELETE RESTRICT | Variant purchased |
| | `unit_price` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | Frozen purchase unit price |
| | `quantity` | INT | NOT NULL, CHECK (`> 0`) | Number of units purchased |
| | `line_total` | NUMERIC(12,2) | NOT NULL, CHECK (`>= 0`) | `unit_price * quantity` |
| `payments` | `payment_id` | UUID | PK, DEFAULT `gen_random_uuid()` | Unique payment record ID |
| | `order_id` | UUID | FK -> `orders(order_id)` ON DELETE RESTRICT | Associated order |
| | `payment_method` | `payment_method_enum`| NOT NULL | STRIPE_SANDBOX, PAYPAL, etc. |
| | `transaction_reference`| VARCHAR(100)| UNIQUE, NOT NULL | Gateway transaction ID |
| | `payment_status` | `payment_status_enum`| NOT NULL, DEFAULT `'PENDING'` | PENDING, AUTHORIZED, CAPTURED |
| | `idempotency_key`| VARCHAR(100) | UNIQUE, NULL | Prevents duplicate processing |
