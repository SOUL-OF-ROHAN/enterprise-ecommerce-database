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
