# Enterprise E-Commerce Database Management System (EDBMS)

## 📸 Screenshots

### Entity Relationship Diagram (ERD)
![Entity Relationship Diagram (ERD)](./docs/screenshots/erd-diagram.png)

[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16.0-blue.svg?logo=postgresql)](https://www.postgresql.org/)
[![Prisma ORM](https://img.shields.io/badge/Prisma-5.22.0-2D3748.svg?logo=prisma)](https://www.prisma.io/)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.6-3178C6.svg?logo=typescript)](https://www.typescriptlang.org/)
[![Docker](https://img.shields.io/badge/Docker-Ready-2496ED.svg?logo=docker)](https://www.docker.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

An enterprise-level, production-grade relational database architecture engineered for modern, high-volume online retail platforms. Designed following strict 3NF normalization, comprehensive ACID guarantees, row-level concurrency control (`SELECT FOR UPDATE`), automated PL/pgSQL stored procedures, audit logging, and materialized reporting views.

---

## 🏛️ System Architecture Overview

```
                          ┌───────────────────────────┐
                          │   Node.js / Express API   │
                          │   (TypeScript + Prisma)   │
                          └─────────────┬─────────────┘
                                        │ Pool / TCP 5432
                                        ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│                       PostgreSQL 16 Enterprise RDBMS                         │
│                                                                             │
│  ┌────────────────────────┐  ┌───────────────────────┐  ┌────────────────┐  │
│  │ 1. Customer Management │  │ 2. Product Management │  │ 3. Inventory   │  │
│  │  - Customers           │  │  - Categories (Tree)  │  │  - Warehouses  │  │
│  │  - Profiles (JSONB)    │  │  - Brands             │  │  - Inventory   │  │
│  │  - Addresses (1:N)     │  │  - Products           │  │  - Stock Txns  │  │
│  │  - Authentication      │  │  - Variants & Images  │  │  - Adjustments │  │
│  └────────────────────────┘  └───────────────────────┘  └────────────────┘  │
│                                                                             │
│  ┌────────────────────────┐  ┌───────────────────────┐  ┌────────────────┐  │
│  │ 4. Shopping Cart       │  │ 5. Order Management   │  │ 6. Payments    │  │
│  │  - Active/Guest Carts  │  │  - Orders (ACID)      │  │  - Transactions│  │
│  │  - Cart Items          │  │  - Price Snapshots    │  │  - Gateway Mock│  │
│  │  - Price Triggers      │  │  - Shipping & Status  │  │  - Refunds     │  │
│  └────────────────────────┘  └───────────────────────┘  └────────────────┘  │
│                                                                             │
│  ┌────────────────────────┐  ┌───────────────────────┐  ┌────────────────┐  │
│  │ 7. Coupons & Discounts │  │ 8. Reviews & Ratings  │  │ 9. Wishlists   │  │
│  │  - Usage Limits        │  │  - Verified Purchases │  │  - User Lists  │  │
│  │  - Min Order Validation│  │  - Auto-Rating Trigger│  │  - Unique Items│  │
│  └────────────────────────┘  └───────────────────────┘  └────────────────┘  │
│                                                                             │
│  ┌───────────────────────────────────────────────────────────────────────┐  │
│  │ 10. Administration, Security & Analytics                              │  │
│  │  - RBAC (Admins, Roles, Permissions)   - Materialized Views (Sales)   │  │
│  │  - Audit Logs (JSONB Old/New)          - Full-Text Search (GIN)       │  │
│  └───────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 🚀 Key Architectural Highlights

1. **Transaction-Safe Order Checkout (`sp_place_order`)**:
   - Executes row-level locking (`SELECT ... FOR UPDATE`) on warehouse inventory to prevent race conditions and overselling during flash sales.
   - Preserves price immutability by snapshotting catalog prices and product names into `order_items`.
   - Freezes customer shipping and billing addresses into immutable JSONB documents inside `orders`.
   - Applies coupon validation logic and automatically logs usage to `coupon_usage`.
2. **Stock Balance Integrity**:
   - Database triggers (`trg_check_negative_inventory`) prevent negative inventory balances at the database engine level.
   - Comprehensive audit logging via `stock_transactions` for every receipt, reservation, fulfillment, and return.
3. **Advanced Performance Indexes**:
   - Partial indexes on active carts, low-stock inventory, and default addresses.
   - Composite B-Tree indexes for customer order history and catalog price sorting.
   - GIN indexes for JSONB variant attributes and Full-Text Search on product catalogs.
4. **Automated Analytics & Reporting**:
   - Standard views for low-stock reorder alerts, fulfillment queues, and payment settlement reconciliation.
   - Materialized views (`mv_monthly_sales_revenue`, `mv_best_selling_products`) with `REFRESH MATERIALIZED VIEW CONCURRENTLY` support.

---

## 📦 Directory Structure

```text
Enterprise-Ecommerce-Database/
├── docker/
│   ├── docker-compose.yml           # PostgreSQL 16 + pgAdmin 4 orchestration
│   ├── Dockerfile                   # Node.js TypeScript API container
│   └── pg_hba.conf                  # Host-based access control configuration
├── sql/
│   ├── 01_schema_ddl.sql            # Tables, enums, keys & constraints
│   ├── 02_indexes.sql               # B-Tree, GIN, composite & partial indexes
│   ├── 03_functions_procedures.sql  # PL/pgSQL stored procedures & utility functions
│   ├── 04_triggers.sql              # Triggers for stock, ratings, updated_at & audit
│   ├── 05_views.sql                 # Views and Materialized Views for reporting
│   ├── 06_seed_sample_data.sql      # Realistic production seed data (20 cust, 30 prod, 15 ord)
│   ├── 07_query_collection.sql      # CRUD, joins, aggregations, CTEs & window queries
│   └── all_in_one_init.sql          # Unified executable master script (140KB+)
├── tests/
│   └── database_test_suite.sql      # Automated integrity, constraint & ACID tests
├── prisma/
│   └── schema.prisma                # Enterprise Prisma ORM schema
├── src/                             # Node.js + Express + TypeScript Backend
│   ├── config/database.ts           # PostgreSQL pool & Prisma singleton
│   ├── services/orderService.ts     # Order placement via stored procedures
│   ├── services/inventoryService.ts # Stock checks & replenishments
│   ├── controllers/orderController.ts
│   └── app.ts                       # Express application entrypoint
├── scripts/
│   ├── backup.ps1 / backup.sh       # Automated pg_dump backup utilities
│   └── restore.ps1 / restore.sh     # pg_restore disaster recovery utilities
├── docs/
│   ├── ERD.md                       # Mermaid diagram & full Data Dictionary
│   ├── RELATIONAL_SCHEMA.md         # 3NF normalization justification
│   ├── TESTING_REPORT.md            # Comprehensive test execution results
│   ├── OPTIMIZATION_REPORT.md       # Indexing strategy & EXPLAIN ANALYZE
│   └── BACKUP_AND_RECOVERY.md       # Disaster recovery, WAL archiving & PITR
├── package.json
├── tsconfig.json
└── README.md
```

---

## ⚡ Quickstart: Running with Docker (Recommended)

### 1. Launch PostgreSQL and pgAdmin 4
From the project root directory, run:
```bash
cd docker
docker-compose up -d
```
The database will automatically initialize all schemas, tables, constraints, indexes, triggers, stored procedures, and sample data using `sql/all_in_one_init.sql`.

### 2. Access Web Management UI (pgAdmin 4)
* **URL**: [http://localhost:5050](http://localhost:5050)
* **Username**: `admin@enterprise-store.com`
* **Password**: `pgadmin_admin_2026`
* **Connection Details in pgAdmin**:
  * Host name/address: `postgres`
  * Port: `5432`
  * Maintenance database: `ecommerce_enterprise`
  * Username: `postgres`
  * Password: `postgres_secure_2026`

---

## 🛠️ Manual Database Setup (CLI or Local PostgreSQL)

If you have a local PostgreSQL 14+ instance installed:

```bash
# 1. Create the database
createdb -U postgres ecommerce_enterprise

# 2. Run the unified initialization script
psql -U postgres -d ecommerce_enterprise -f sql/all_in_one_init.sql

# 3. Execute the automated test suite
psql -U postgres -d ecommerce_enterprise -f tests/database_test_suite.sql
```

---

## 🧪 Running Database Tests

The automated test suite in `tests/database_test_suite.sql` tests all constraints and transactions:

```bash
psql -U postgres -d ecommerce_enterprise -f tests/database_test_suite.sql
```

**Verified Test Categories**:
- `[PASS]` Test 1.1: Unique email enforcement
- `[PASS]` Test 1.2: Unique SKU enforcement
- `[PASS]` Test 2.1: NOT NULL constraint checks
- `[PASS]` Test 3.1: Foreign Key referential cascade/orphan protection
- `[PASS]` Test 4.1: Negative product price check rejection
- `[PASS]` Test 4.2: Review rating bounds verification (1-5)
- `[PASS]` Test 5.1: Negative inventory trigger prevention
- `[PASS]` Test 6.1: `sp_place_order` transaction-safe checkout
- `[PASS]` Test 7.1: Concurrency row-level locking (`SELECT FOR UPDATE NOWAIT`)
- `[PASS]` Test 8.1: Query execution plan optimization (`EXPLAIN ANALYZE`)

---

## 💻 Backend Integration (Node.js & TypeScript)

Install dependencies and start the backend service:
```bash
# Install NPM dependencies
npm install

# Generate Prisma Client
npm run prisma:generate

# Start development server
npm run dev
```

### Key API Endpoints
* `GET /health`: Engine connectivity and server timestamp.
* `GET /api/catalog`: Cached view of published products with pricing ranges.
* `GET /api/inventory/low-stock`: Immediate replenishment alerts.
* `POST /api/orders/checkout`: Atomic order creation invoking `sp_place_order`.
* `POST /api/orders/:orderId/pay`: Payment processing invoking `sp_process_payment`.
* `POST /api/orders/:orderId/cancel`: Order cancellation & inventory restock invoking `sp_cancel_order`.
* `GET /api/reports/monthly-sales`: Executive monthly revenue summary from Materialized View.

---

## 🔒 Security Best Practices Implemented
* **Zero Plaintext Credentials**: Customer passwords stored with cryptographic salt and hash; administrative users isolated in separate RBAC tables.
* **PCI-DSS Compliance Principle**: Raw credit card numbers and CVVs are strictly forbidden from database storage; tokenized transaction references and sandbox gateway payloads are used exclusively.
* **SQL Injection Immunity**: All backend operations execute parameterized queries or invocation of compiled PL/pgSQL stored routines.

---

## 📄 License
This project is open-source under the [MIT License](LICENSE). Suitable for academic submissions, enterprise production reference architectures, and professional technical portfolios.
