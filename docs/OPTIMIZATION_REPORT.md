# Enterprise PostgreSQL Database Performance Optimization & Tuning Report

## 1. Indexing Strategy & Architectural Rationale

To support high-throughput OLTP checkout operations alongside real-time analytical reporting, the database utilizes four distinct index classes:

### A. Foreign Key Covering B-Tree Indexes
In PostgreSQL, foreign key constraints do **not** automatically create indexes on referencing child columns. Without explicit indexes, executing an `UPDATE` or `DELETE` on a parent row triggers a full sequential scan across the child table to check for referential constraints, crippling throughput.
* **Implemented Covering Indexes**:
  * `idx_order_items_order_id ON order_items(order_id)`
  * `idx_inventory_variant_id ON inventory(product_variant_id)`
  * `idx_payments_order_id ON payments(order_id)`
  * `idx_cart_items_cart_id ON cart_items(cart_id)`

### B. High-Selectivity Partial Indexes
Partial indexes index only a subset of rows satisfying a constant `WHERE` predicate. This produces compact index trees that fit in RAM cache:
* `idx_shopping_carts_active ON shopping_carts(customer_id) WHERE status = 'ACTIVE'`:
  Only 5-10% of shopping carts are active; 90%+ are converted or abandoned. Indexing only active carts reduces index footprint by over 80%.
* `idx_cust_addresses_default ON customer_addresses(customer_id) WHERE is_default = TRUE`:
  Finds the customer's default delivery address in $O(1)$ time without scanning past addresses.
* `idx_inventory_low_stock ON inventory(warehouse_id, product_variant_id) WHERE quantity_on_hand <= reorder_point`:
  Enables warehouse procurement systems to query low-stock items instantly without scanning well-stocked inventory lines.

### C. Multi-Column Composite Indexes
Designed to satisfy both equality filters and ordering requirements (`WHERE ... ORDER BY ...`):
* `idx_orders_cust_placed_at ON orders(customer_id, placed_at DESC)`:
  Delivers customer order history pages sorted chronologically in a single index-only or index scan without an in-memory sort pass (`SortMethod: quicksort`).
* `idx_products_cat_status_price ON products(category_id, status, base_price)`:
  Satisfies catalog category browsing with price filtering and sorting.

### D. Generalized Inverted Indexes (GIN) for Semi-Structured Data
* `idx_product_variants_attrs_gin ON product_variants USING GIN (attributes)`:
  Accelerates JSONB containment queries (e.g., `WHERE attributes @> '{"color": "Midnight Black"}'`).
* `idx_products_fts_gin ON products USING GIN (to_tsvector('english', name || ' ' || COALESCE(description, '')))`:
  Powers e-commerce search bar queries with dictionary stem matching and ranking without requiring external search engines.

---

## 2. Table Partitioning Architecture (Recommended for Scale)

For enterprise scale (tens of millions of orders and ledger entries annually), we recommend native declarative partitioning by Range:

### Partitioning `orders` by Order Date (`placed_at`)
```sql
CREATE TABLE orders_partitioned (
    order_id UUID DEFAULT gen_random_uuid(),
    order_number VARCHAR(32) NOT NULL,
    customer_id UUID NOT NULL,
    order_status order_status_enum NOT NULL,
    placed_at TIMESTAMPTZ NOT NULL,
    total_amount NUMERIC(12,2) NOT NULL,
    ...
    PRIMARY KEY (order_id, placed_at)
) PARTITION BY RANGE (placed_at);

-- Partitions by Quarter
CREATE TABLE orders_y2026_q1 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2026-01-01 00:00:00+00') TO ('2026-04-01 00:00:00+00');
CREATE TABLE orders_y2026_q2 PARTITION OF orders_partitioned
    FOR VALUES FROM ('2026-04-01 00:00:00+00') TO ('2026-07-01 00:00:00+00');
```
* **Benefits**:
  * **Partition Pruning**: Queries for recent orders only scan active quarters.
  * **Maintenance & Archival**: Historical quarters (e.g., older than 7 years) can be detached (`ALTER TABLE ... DETACH PARTITION`) and archived to cold cloud storage without table locks.

---

## 3. PostgreSQL Server Configuration Recommendations

Production settings for a dedicated database instance (16-core CPU, 64GB RAM):

| Parameter | Recommended Setting | Default Value | Rationale |
| :--- | :--- | :--- | :--- |
| `shared_buffers` | `16GB` | `128MB` | 25% of system RAM dedicated to PostgreSQL buffer pool |
| `effective_cache_size`| `48GB` | `4GB` | Informs query planner of available OS disk cache |
| `work_mem` | `32MB` | `4MB` | Memory for sorting/hash operations per query connection |
| `maintenance_work_mem`| `2GB` | `64MB` | Speeds up index creation, `VACUUM`, and foreign keys |
| `random_page_cost` | `1.1` | `4.0` | Calibrated for NVMe SSD storage (avoids penalizing index scans)|
| `wal_buffers` | `64MB` | `-1` (512kB) | Minimizes disk I/O bottlenecks during peak checkout bursts |
| `checkpoint_completion_target`| `0.9` | `0.5` | Smooths checkpoint I/O over longer intervals |
| `max_connections` | `300` | `100` | Supports application server connection pools |
| `autovacuum_vacuum_scale_factor`| `0.05` | `0.20` | Triggers background vacuuming earlier (5% change threshold)|
