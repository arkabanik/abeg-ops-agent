-- ============================================================================
-- ABEG Ops dummy data - two-business seed for verifying business isolation
--
-- Run AFTER init_datasource.sql, on a database whose schema is freshly created:
--   docker exec -i postgrest-db psql -U postgres -d app_db -v ON_ERROR_STOP=1 < init-dummy-data.sql
--
-- Businesses seeded (every table below gets rows for BOTH):
--   abeg_business  ABEG Business  (handloom / ethnic wear, Kolkata)
--   hnm_business   HNM Business   (fast fashion,            Bengaluru)
--
-- The two businesses DELIBERATELY have different row counts, so a count that
-- matches the wrong tenant is easy to spot:
--   abeg_business: 2 pickups, 2 vendors, 5 customers, 3 batches, 5 products,  9 items,  6 orders
--   hnm_business : 3 pickups, 3 vendors, 8 customers, 4 batches, 7 products, 14 items, 10 orders
-- Orders cover standard, return, ad-hoc, partial COD, COD and prepaid; hnm_business
-- also has a cancelled (refunded) order.
--
-- Natural IDs (CUST001, VEN001, BATCH001, ORD-1001 ...) are DELIBERATELY the
-- same in both businesses, with different content, so a missing business_id
-- filter or a leaking join shows up immediately as wrong/duplicated rows.
--
-- NOTE: init_datasource.sql also inserts a 'default_business' row into
-- api.businesses; that tenant gets no data here. Point BUSINESS_ID in .env at
-- abeg_business or hnm_business.
--
-- Runs as the postgres superuser (bypasses RLS). NOT idempotent: run once per
-- fresh database.
-- ============================================================================

BEGIN;

INSERT INTO api.businesses (business_id, business_name) VALUES
    ('abeg_business', 'ABEG Business'),
    ('hnm_business', 'HNM Business');

-- ############################################################################
-- BUSINESS: abeg_business (ABEG Business)
-- ############################################################################

-- pickup_addresses
INSERT INTO api.pickup_addresses (business_id, pickup_address_name, pickup_address_complete, pickup_address_pincode, pickup_address_city, pickup_address_state, pickup_address_phone) VALUES
    ('abeg_business', 'Main Warehouse', 'Plot 12, Industrial Estate, Kolkata', '700001', 'Kolkata', 'West Bengal', '+919830010010'),
    ('abeg_business', 'City Store', 'Shop 4, Market Road, Kolkata', '700002', 'Kolkata', 'West Bengal', '+919830010011');

-- vendors
INSERT INTO api.vendors (business_id, vendor_id, vendor_name, vendor_code, vendor_city, vendor_state, vendor_gstin) VALUES
    ('abeg_business', 'VEN001', 'Bengal Looms Pvt Ltd', 'BLM', 'Kolkata', 'West Bengal', '19AABCB1234F1Z5'),
    ('abeg_business', 'VEN002', 'Shantipur Weavers', 'SHW', 'Shantipur', 'West Bengal', '19AAECS5678K1Z2');

-- vendor_pii
INSERT INTO api.vendor_pii (business_id, vendor_id, vendor_address, vendor_pincode, vendor_contact_name, vendor_contact_phone, vendor_alternate_number, vendor_contact_email) VALUES
    ('abeg_business', 'VEN001', 'Unit 1, Industrial Area, Kolkata', '700001', 'Bengal Contact', '+919830010020', '+919830010030', 'sales1@blm.abeg.example'),
    ('abeg_business', 'VEN002', 'Unit 2, Industrial Area, Shantipur', '741404', 'Shantipur Contact', '+919830010021', '+919830010031', 'sales2@shw.abeg.example');

-- customers
INSERT INTO api.customers (business_id, customer_id, customer_first_name, customer_last_name, customer_status, customer_type_code, customer_type, customer_joining_date) VALUES
    ('abeg_business', 'CUST001', 'Arjun', 'Sen', 'ACTIVE', 'RC', 'Retail', '2026-01-01'),
    ('abeg_business', 'CUST002', 'Meera', 'Das', 'ACTIVE', 'EC', 'Ecomm', '2026-02-02'),
    ('abeg_business', 'CUST003', 'Rahul', 'Ghosh', 'ACTIVE', 'MC', 'Media', '2026-03-03'),
    ('abeg_business', 'CUST004', 'Sneha', 'Roy', 'ACTIVE', NULL, NULL, '2026-04-04'),
    ('abeg_business', 'CUST005', 'Kabir', 'Dutta', 'INACTIVE', 'RC', 'Retail', '2026-05-05');

-- customer_pii (the last customers intentionally have none)
INSERT INTO api.customer_pii (business_id, customer_id, customer_phone_number, customer_alt_phone_number, customer_email, customer_date_of_birth) VALUES
    ('abeg_business', 'CUST001', '+919830010100', '+919830010200', 'arjun.sen@abeg.example', '1990-01-01'),
    ('abeg_business', 'CUST002', '+919830010101', NULL, 'meera.das@abeg.example', '1991-02-02'),
    ('abeg_business', 'CUST003', '+919830010102', '+919830010202', 'rahul.ghosh@abeg.example', '1992-03-03'),
    ('abeg_business', 'CUST004', '+919830010103', NULL, 'sneha.roy@abeg.example', '1993-04-04');

-- batches
INSERT INTO api.batches (business_id, batch_id, vendor_id, batch_order_date, batch_received_date, batch_status) VALUES
    ('abeg_business', 'BATCH001', 'VEN001', '2026-09-01', '2026-09-15', 'RECEIVED'),
    ('abeg_business', 'BATCH002', 'VEN002', '2026-09-20', '2026-10-05', 'CONFIRMED'),
    ('abeg_business', 'BATCH003', 'VEN001', '2026-11-20', NULL, 'PLACED');

-- products
INSERT INTO api.products (business_id, product_name, product_code, product_sku, product_master_qr_code, product_type, product_type_code, product_attribute_json, product_sell_price, product_discount_code, product_discount_amount, product_status, product_description, product_hsn_code, product_tax_rate, vendor_id, vendor_code) VALUES
    ('abeg_business', 'Cotton Kurta Indigo M', 'KRT001', 'KURTA-IND-M', 'QR-KURTA-IND-M', 'Kurta', 'KRT', '{"size": "M", "color": "Indigo", "fabric": "Cotton"}'::jsonb, 1299, 'SEASON', 100, 'PUBLISHED', 'Hand-block printed cotton kurta.', '6105', 5, 'VEN001', 'BLM'),
    ('abeg_business', 'Handloom Saree Maroon', 'SAR001', 'SAREE-MRN', 'QR-SAREE-MRN', 'Saree', 'SAR', '{"color": "Maroon", "fabric": "Handloom cotton silk"}'::jsonb, 3499, NULL, 0, 'PUBLISHED', 'Traditional handloom saree.', '5007', 5, 'VEN001', 'BLM'),
    ('abeg_business', 'Linen Shirt White L', 'SHT001', 'SHIRT-WHT-L', 'QR-SHIRT-WHT-L', 'Shirt', 'SHT', '{"size": "L", "color": "White", "fabric": "Linen"}'::jsonb, 1799, 'SEASON', 200, 'PUBLISHED', 'Breathable linen shirt.', '6105', 12, 'VEN002', 'SHW'),
    ('abeg_business', 'Leather Belt Brown', 'BLT001', 'BELT-BRN', 'QR-BELT-BRN', 'Accessory', 'ACC', '{"color": "Brown", "material": "Leather"}'::jsonb, 899, NULL, 0, 'PUBLISHED', 'Full-grain leather belt.', '4203', 12, 'VEN002', 'SHW'),
    ('abeg_business', 'Silk Dupatta Gold', 'DUP001', 'DUPATTA-GLD', 'QR-DUPATTA-GLD', 'Dupatta', 'DUP', '{"color": "Gold", "fabric": "Silk"}'::jsonb, 1599, NULL, 0, 'DRAFT', 'Draft listing, not yet live.', '5007', 5, 'VEN002', 'SHW');

-- product_media (exactly one primary per product; product E has none primary)
INSERT INTO api.product_media (business_id, product_sku, product_media_filename, product_media_type, product_media_sort_order, product_media_is_primary, product_media_alt_text) VALUES
    ('abeg_business', 'KURTA-IND-M', 'kurta-ind-m-front.jpg', 'JPG', 0, TRUE, 'Cotton Kurta Indigo M front view'),
    ('abeg_business', 'KURTA-IND-M', 'kurta-ind-m-back.png', 'PNG', 1, FALSE, 'Cotton Kurta Indigo M back view'),
    ('abeg_business', 'SAREE-MRN', 'saree-mrn-front.jpg', 'JPG', 0, TRUE, 'Handloom Saree Maroon front view'),
    ('abeg_business', 'SAREE-MRN', 'saree-mrn-back.png', 'PNG', 1, FALSE, 'Handloom Saree Maroon back view'),
    ('abeg_business', 'SHIRT-WHT-L', 'shirt-wht-l-front.jpg', 'JPG', 0, TRUE, 'Linen Shirt White L front view'),
    ('abeg_business', 'SHIRT-WHT-L', 'shirt-wht-l-back.png', 'PNG', 1, FALSE, 'Linen Shirt White L back view'),
    ('abeg_business', 'BELT-BRN', 'belt-brn-main.webp', 'WEBP', 0, TRUE, 'Leather Belt Brown'),
    ('abeg_business', 'DUPATTA-GLD', 'dupatta-gld-teaser.mp4', 'MP4', 0, FALSE, 'Silk Dupatta Gold teaser');

-- product_item
INSERT INTO api.product_item (business_id, product_id, product_sl_number, product_sku, product_master_sku, product_buy_price, product_item_status, product_item_status_reason, comment, batch_id) VALUES
    ('abeg_business', 'PID-KRT001-001', '001', 'KURTA-IND-M', 'KURTA-IND-M-001', 714.45, 'RETURNED', 'Customer return for ORD-1004', NULL, 'BATCH001'),
    ('abeg_business', 'PID-KRT001-002', '002', 'KURTA-IND-M', 'KURTA-IND-M-002', 714.45, 'AVAILABLE', NULL, NULL, 'BATCH001'),
    ('abeg_business', 'PID-SAR001-001', '001', 'SAREE-MRN', 'SAREE-MRN-001', 1924.45, 'SOLD', 'Sold in ORD-1002', NULL, 'BATCH001'),
    ('abeg_business', 'PID-SAR001-002', '002', 'SAREE-MRN', 'SAREE-MRN-002', 1924.45, 'RESERVED', 'Reserved for ORD-1006', NULL, 'BATCH001'),
    ('abeg_business', 'PID-SHT001-001', '001', 'SHIRT-WHT-L', 'SHIRT-WHT-L-001', 989.45, 'SOLD', 'Sold in ORD-1002', NULL, 'BATCH002'),
    ('abeg_business', 'PID-SHT001-002', '002', 'SHIRT-WHT-L', 'SHIRT-WHT-L-002', 989.45, 'REJECTED', 'Failed quality check', 'Damaged in transit', 'BATCH002'),
    ('abeg_business', 'PID-BLT001-001', '001', 'BELT-BRN', 'BELT-BRN-001', 494.45, 'RESERVED', 'Reserved for ORD-1003', NULL, 'BATCH002'),
    ('abeg_business', 'PID-BLT001-002', '002', 'BELT-BRN', 'BELT-BRN-002', 494.45, 'SOLD', 'Sold in ORD-1005', NULL, 'BATCH002'),
    ('abeg_business', 'PID-BLT001-003', '003', 'BELT-BRN', 'BELT-BRN-003', 494.45, 'AVAILABLE', NULL, NULL, 'BATCH002');

-- orders (RETURN order ORD-1004 references ORD-1001, so ORD-1001 is inserted first)
INSERT INTO api.orders (business_id, order_id, customer_id, order_type, original_order_id, order_channel, order_coupon_code, order_coupon_discount, order_date_time, order_status, contain_documents, order_total_amount) VALUES
    ('abeg_business', 'ORD-1001', 'CUST001', 'STANDARD', NULL, 'WEBSITE', NULL, 0, '2026-11-03 10:15:00+05:30', 'DELIVERED', FALSE, 1279),
    ('abeg_business', 'ORD-1002', 'CUST002', 'STANDARD', NULL, 'INSTAGRAM', 'WELCOME10', 100, '2026-11-10 18:40:00+05:30', 'DISPATCHED', FALSE, 5148),
    ('abeg_business', 'ORD-1003', 'CUST003', 'STANDARD', NULL, 'WHATSAPP', NULL, 0, '2026-11-18 12:05:00+05:30', 'PLACED', FALSE, 1019),
    ('abeg_business', 'ORD-1004', 'CUST001', 'RETURN', 'ORD-1001', 'WEBSITE', NULL, 0, '2026-11-19 09:30:00+05:30', 'RETURN_INITIATED', FALSE, 1199),
    ('abeg_business', 'ORD-1005', 'CUST004', 'ADHOC', NULL, 'STALL', NULL, 0, '2026-11-21 16:20:00+05:30', 'FULFILLED', FALSE, 899),
    ('abeg_business', 'ORD-1006', 'CUST002', 'STANDARD', NULL, 'FACEBOOK', NULL, 0, '2026-11-25 20:10:00+05:30', 'CONFIRMED', FALSE, 3649);

-- order_addresses
INSERT INTO api.order_addresses (business_id, order_id, order_address_type, order_address_complete, order_address_landmark, order_address_pincode, order_address_city, order_address_state) VALUES
    ('abeg_business', 'ORD-1001', 'SHIPPING', '10, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1001', 'BILLING', '20, Residency Road, Kolkata', NULL, '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1002', 'SHIPPING', '11, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1003', 'SHIPPING', '12, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1003', 'BILLING', '22, Residency Road, Kolkata', NULL, '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1004', 'SHIPPING', '10, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1005', 'SHIPPING', '13, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal'),
    ('abeg_business', 'ORD-1006', 'SHIPPING', '11, Lake View Apartments, Kolkata', 'Near Metro Station', '700001', 'Kolkata', 'West Bengal');

-- order_charges
INSERT INTO api.order_charges (business_id, order_id, order_delivery_charges, order_packing_charges, order_cod_charges, order_transaction_fee, order_goodies_charges) VALUES
    ('abeg_business', 'ORD-1001', 60, 20, 0, 0, 0),
    ('abeg_business', 'ORD-1002', 80, 20, 50, 0, 0),
    ('abeg_business', 'ORD-1003', 60, 20, 0, 15, 25),
    ('abeg_business', 'ORD-1004', 0, 0, 0, 0, 0),
    ('abeg_business', 'ORD-1005', 0, 0, 0, 0, 0),
    ('abeg_business', 'ORD-1006', 80, 20, 50, 0, 0);

-- order_delivery_details (pickup_address_id is looked up: it is a generated identity)
INSERT INTO api.order_delivery_details (business_id, order_id, order_tag, pickup_address_id, reseller_name, send_notification, verified_order) VALUES
    ('abeg_business', 'ORD-1001', 'web', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('abeg_business', 'ORD-1002', 'insta', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'Main Warehouse'), 'Style Sisters', TRUE, TRUE),
    ('abeg_business', 'ORD-1003', 'wa', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'City Store'), NULL, TRUE, FALSE),
    ('abeg_business', 'ORD-1004', 'return', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('abeg_business', 'ORD-1005', 'stall', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'City Store'), NULL, TRUE, TRUE),
    ('abeg_business', 'ORD-1006', 'fb', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'abeg_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE);

-- order_items (order_item_net_price is generated)
INSERT INTO api.order_items (business_id, order_id, product_sku, product_master_sku, order_item_price, order_item_discount) VALUES
    ('abeg_business', 'ORD-1001', 'KURTA-IND-M', 'KURTA-IND-M-001', 1299, 100),
    ('abeg_business', 'ORD-1002', 'SAREE-MRN', 'SAREE-MRN-001', 3499, 0),
    ('abeg_business', 'ORD-1002', 'SHIRT-WHT-L', 'SHIRT-WHT-L-001', 1799, 200),
    ('abeg_business', 'ORD-1003', 'BELT-BRN', 'BELT-BRN-001', 899, 0),
    ('abeg_business', 'ORD-1004', 'KURTA-IND-M', 'KURTA-IND-M-001', 1299, 100),
    ('abeg_business', 'ORD-1005', 'BELT-BRN', 'BELT-BRN-002', 899, 0),
    ('abeg_business', 'ORD-1006', 'SAREE-MRN', 'SAREE-MRN-002', 3499, 0);

-- order_payments
INSERT INTO api.order_payments (business_id, order_id, order_payment_type, order_payment_method, order_payment_partial_cod, order_payment_paid_amount, order_payment_pending_amount, order_payment_status) VALUES
    ('abeg_business', 'ORD-1001', 'PREPAID', 'UPI', FALSE, 1279, 0, 'PAID'),
    ('abeg_business', 'ORD-1002', 'COD', 'COD', FALSE, 0, 5148, 'PENDING'),
    ('abeg_business', 'ORD-1003', 'PREPAID', 'CREDIT_CARD', FALSE, 1019, 0, 'PAID'),
    ('abeg_business', 'ORD-1004', 'PREPAID', 'UPI', FALSE, 1199, 0, 'REFUNDED'),
    ('abeg_business', 'ORD-1005', 'PREPAID', 'CASH', FALSE, 899, 0, 'PAID'),
    ('abeg_business', 'ORD-1006', 'COD', 'COD', TRUE, 200, 3449, 'OUTSTANDING');

-- ############################################################################
-- BUSINESS: hnm_business (HNM Business)
-- ############################################################################

-- pickup_addresses
INSERT INTO api.pickup_addresses (business_id, pickup_address_name, pickup_address_complete, pickup_address_pincode, pickup_address_city, pickup_address_state, pickup_address_phone) VALUES
    ('hnm_business', 'Main Warehouse', 'Plot 12, Industrial Estate, Bengaluru', '560001', 'Bengaluru', 'Karnataka', '+919880030010'),
    ('hnm_business', 'City Store', 'Shop 4, Market Road, Bengaluru', '560002', 'Bengaluru', 'Karnataka', '+919880030011'),
    ('hnm_business', 'Returns Hub', 'Gate 2, Logistics Park, Bengaluru', '560003', 'Bengaluru', 'Karnataka', '+919880030012');

-- vendors
INSERT INTO api.vendors (business_id, vendor_id, vendor_name, vendor_code, vendor_city, vendor_state, vendor_gstin) VALUES
    ('hnm_business', 'VEN001', 'Tiruppur Knit Exports', 'TKE', 'Tiruppur', 'Tamil Nadu', '33AAACT1111H1Z7'),
    ('hnm_business', 'VEN002', 'Ludhiana Denim Mills', 'LDM', 'Ludhiana', 'Punjab', '03AABCL2222Q1Z4'),
    ('hnm_business', 'VEN003', 'Surat Textile Park', 'STP', 'Surat', 'Gujarat', '24AAACS3333R1Z6');

-- vendor_pii
INSERT INTO api.vendor_pii (business_id, vendor_id, vendor_address, vendor_pincode, vendor_contact_name, vendor_contact_phone, vendor_alternate_number, vendor_contact_email) VALUES
    ('hnm_business', 'VEN001', 'Unit 1, Industrial Area, Tiruppur', '641601', 'Tiruppur Contact', '+919880030020', '+919880030030', 'sales1@tke.hnm.example'),
    ('hnm_business', 'VEN002', 'Unit 2, Industrial Area, Ludhiana', '141001', 'Ludhiana Contact', '+919880030021', '+919880030031', 'sales2@ldm.hnm.example'),
    ('hnm_business', 'VEN003', 'Unit 3, Industrial Area, Surat', '395003', 'Surat Contact', '+919880030022', '+919880030032', 'sales3@stp.hnm.example');

-- customers
INSERT INTO api.customers (business_id, customer_id, customer_first_name, customer_last_name, customer_status, customer_type_code, customer_type, customer_joining_date) VALUES
    ('hnm_business', 'CUST001', 'Ananya', 'Rao', 'ACTIVE', 'RC', 'Retail', '2026-01-01'),
    ('hnm_business', 'CUST002', 'Karthik', 'Reddy', 'ACTIVE', 'EC', 'Ecomm', '2026-02-02'),
    ('hnm_business', 'CUST003', 'Divya', 'Menon', 'ACTIVE', 'MC', 'Media', '2026-03-03'),
    ('hnm_business', 'CUST004', 'Suresh', 'Pillai', 'ACTIVE', NULL, NULL, '2026-04-04'),
    ('hnm_business', 'CUST005', 'Lakshmi', 'Hegde', 'ACTIVE', 'RC', 'Retail', '2026-05-05'),
    ('hnm_business', 'CUST006', 'Manoj', 'Nambiar', 'ACTIVE', 'EC', 'Ecomm', '2026-06-06'),
    ('hnm_business', 'CUST007', 'Pooja', 'Shetty', 'ACTIVE', 'RC', 'Retail', '2026-07-07'),
    ('hnm_business', 'CUST008', 'Varun', 'Gowda', 'BLOCKED', NULL, NULL, '2026-08-08');

-- customer_pii (the last customers intentionally have none)
INSERT INTO api.customer_pii (business_id, customer_id, customer_phone_number, customer_alt_phone_number, customer_email, customer_date_of_birth) VALUES
    ('hnm_business', 'CUST001', '+919880030100', '+919880030200', 'ananya.rao@hnm.example', '1990-01-01'),
    ('hnm_business', 'CUST002', '+919880030101', NULL, 'karthik.reddy@hnm.example', '1991-02-02'),
    ('hnm_business', 'CUST003', '+919880030102', '+919880030202', 'divya.menon@hnm.example', '1992-03-03'),
    ('hnm_business', 'CUST004', '+919880030103', NULL, 'suresh.pillai@hnm.example', '1993-04-04'),
    ('hnm_business', 'CUST005', '+919880030104', '+919880030204', 'lakshmi.hegde@hnm.example', '1994-05-05'),
    ('hnm_business', 'CUST006', '+919880030105', NULL, 'manoj.nambiar@hnm.example', '1995-06-06'),
    ('hnm_business', 'CUST007', '+919880030106', '+919880030206', 'pooja.shetty@hnm.example', '1996-07-07');

-- batches
INSERT INTO api.batches (business_id, batch_id, vendor_id, batch_order_date, batch_received_date, batch_status) VALUES
    ('hnm_business', 'BATCH001', 'VEN001', '2026-09-05', '2026-09-20', 'RECEIVED'),
    ('hnm_business', 'BATCH002', 'VEN002', '2026-09-25', '2026-10-12', 'CONFIRMED'),
    ('hnm_business', 'BATCH003', 'VEN003', '2026-10-20', '2026-10-30', 'RECEIVED'),
    ('hnm_business', 'BATCH004', 'VEN001', '2026-11-18', NULL, 'PLACED');

-- products
INSERT INTO api.products (business_id, product_name, product_code, product_sku, product_master_qr_code, product_type, product_type_code, product_attribute_json, product_sell_price, product_discount_code, product_discount_amount, product_status, product_description, product_hsn_code, product_tax_rate, vendor_id, vendor_code) VALUES
    ('hnm_business', 'Oversized Cotton Tee White', 'TEE001', 'TEE-OVR-WHT', 'QR-TEE-OVR-WHT', 'T-Shirt', 'TEE', '{"size": "M", "color": "White", "fit": "Oversized"}'::jsonb, 799, 'SEASON', 100, 'PUBLISHED', 'Heavyweight cotton tee.', '6109', 5, 'VEN001', 'TKE'),
    ('hnm_business', 'Puffer Jacket Black', 'JKT001', 'JACKET-PUF-BLK', 'QR-JACKET-PUF-BLK', 'Jacket', 'JKT', '{"size": "L", "color": "Black", "fill": "Recycled polyester"}'::jsonb, 4999, NULL, 0, 'PUBLISHED', 'Lightweight puffer jacket.', '6201', 12, 'VEN001', 'TKE'),
    ('hnm_business', 'Slim Fit Jeans Blue', 'JNS001', 'JEANS-SLM-BLU', 'QR-JEANS-SLM-BLU', 'Jeans', 'JNS', '{"waist": 32, "color": "Blue", "stretch": true}'::jsonb, 2299, 'SEASON', 300, 'PUBLISHED', 'Stretch denim slim fit jeans.', '6203', 12, 'VEN002', 'LDM'),
    ('hnm_business', 'Canvas Tote Bag', 'BAG001', 'TOTE-CNV', 'QR-TOTE-CNV', 'Bag', 'BAG', '{"color": "Natural", "capacity_l": 15}'::jsonb, 999, NULL, 0, 'PUBLISHED', 'Everyday canvas tote.', '4202', 18, 'VEN002', 'LDM'),
    ('hnm_business', 'Pleated Midi Skirt', 'SKT001', 'SKIRT-PLT-MIDI', 'QR-SKIRT-PLT-MIDI', 'Skirt', 'SKT', '{"color": "Olive"}'::jsonb, 1899, NULL, 0, 'DRAFT', 'Draft listing, not yet live.', '6104', 12, 'VEN002', 'LDM'),
    ('hnm_business', 'Linen Shirt Sage', 'SHT002', 'SHIRT-LIN-SAGE', 'QR-SHIRT-LIN-SAGE', 'Shirt', 'SHT', '{"size": "M", "color": "Sage"}'::jsonb, 1599, 'SEASON', 200, 'PUBLISHED', 'Relaxed linen shirt.', '6205', 12, 'VEN003', 'STP'),
    ('hnm_business', 'Printed Silk Scarf', 'SCF001', 'SCARF-SILK-PRT', 'QR-SCARF-SILK-PRT', 'Accessory', 'ACC', '{"color": "Multi", "material": "Silk"}'::jsonb, 1299, NULL, 0, 'PUBLISHED', 'Printed silk scarf.', '6214', 12, 'VEN003', 'STP');

-- product_media (exactly one primary per product; product E has none primary)
INSERT INTO api.product_media (business_id, product_sku, product_media_filename, product_media_type, product_media_sort_order, product_media_is_primary, product_media_alt_text) VALUES
    ('hnm_business', 'TEE-OVR-WHT', 'tee-ovr-wht-front.jpg', 'JPG', 0, TRUE, 'Oversized Cotton Tee White front view'),
    ('hnm_business', 'TEE-OVR-WHT', 'tee-ovr-wht-back.png', 'PNG', 1, FALSE, 'Oversized Cotton Tee White back view'),
    ('hnm_business', 'JACKET-PUF-BLK', 'jacket-puf-blk-front.jpg', 'JPG', 0, TRUE, 'Puffer Jacket Black front view'),
    ('hnm_business', 'JACKET-PUF-BLK', 'jacket-puf-blk-back.png', 'PNG', 1, FALSE, 'Puffer Jacket Black back view'),
    ('hnm_business', 'JEANS-SLM-BLU', 'jeans-slm-blu-front.jpg', 'JPG', 0, TRUE, 'Slim Fit Jeans Blue front view'),
    ('hnm_business', 'JEANS-SLM-BLU', 'jeans-slm-blu-back.png', 'PNG', 1, FALSE, 'Slim Fit Jeans Blue back view'),
    ('hnm_business', 'TOTE-CNV', 'tote-cnv-main.webp', 'WEBP', 0, TRUE, 'Canvas Tote Bag'),
    ('hnm_business', 'SKIRT-PLT-MIDI', 'skirt-plt-midi-teaser.mp4', 'MP4', 0, FALSE, 'Pleated Midi Skirt teaser'),
    ('hnm_business', 'SHIRT-LIN-SAGE', 'shirt-lin-sage-main.webp', 'WEBP', 0, TRUE, 'Linen Shirt Sage'),
    ('hnm_business', 'SCARF-SILK-PRT', 'scarf-silk-prt-front.jpg', 'JPG', 0, TRUE, 'Printed Silk Scarf front view'),
    ('hnm_business', 'SCARF-SILK-PRT', 'scarf-silk-prt-back.png', 'PNG', 1, FALSE, 'Printed Silk Scarf back view');

-- product_item
INSERT INTO api.product_item (business_id, product_id, product_sl_number, product_sku, product_master_sku, product_buy_price, product_item_status, product_item_status_reason, comment, batch_id) VALUES
    ('hnm_business', 'PID-TEE001-001', '001', 'TEE-OVR-WHT', 'TEE-OVR-WHT-001', 439.45, 'RETURNED', 'Customer return for ORD-1004', NULL, 'BATCH001'),
    ('hnm_business', 'PID-TEE001-002', '002', 'TEE-OVR-WHT', 'TEE-OVR-WHT-002', 439.45, 'SOLD', 'Sold in ORD-1007', NULL, 'BATCH001'),
    ('hnm_business', 'PID-TEE001-003', '003', 'TEE-OVR-WHT', 'TEE-OVR-WHT-003', 439.45, 'AVAILABLE', 'Order ORD-1010 cancelled, back in stock', NULL, 'BATCH001'),
    ('hnm_business', 'PID-JKT001-001', '001', 'JACKET-PUF-BLK', 'JACKET-PUF-BLK-001', 2749.45, 'SOLD', 'Sold in ORD-1002', NULL, 'BATCH001'),
    ('hnm_business', 'PID-JKT001-002', '002', 'JACKET-PUF-BLK', 'JACKET-PUF-BLK-002', 2749.45, 'RESERVED', 'Reserved for ORD-1006', NULL, 'BATCH001'),
    ('hnm_business', 'PID-JNS001-001', '001', 'JEANS-SLM-BLU', 'JEANS-SLM-BLU-001', 1264.45, 'SOLD', 'Sold in ORD-1002', NULL, 'BATCH002'),
    ('hnm_business', 'PID-JNS001-002', '002', 'JEANS-SLM-BLU', 'JEANS-SLM-BLU-002', 1264.45, 'REJECTED', 'Failed quality check', 'Stitching defect on waistband', 'BATCH002'),
    ('hnm_business', 'PID-JNS001-003', '003', 'JEANS-SLM-BLU', 'JEANS-SLM-BLU-003', 1264.45, 'RESERVED', 'Reserved for ORD-1003', NULL, 'BATCH002'),
    ('hnm_business', 'PID-BAG001-001', '001', 'TOTE-CNV', 'TOTE-CNV-001', 549.45, 'SOLD', 'Sold in ORD-1005', NULL, 'BATCH002'),
    ('hnm_business', 'PID-BAG001-002', '002', 'TOTE-CNV', 'TOTE-CNV-002', 549.45, 'RESERVED', 'Reserved for ORD-1009', NULL, 'BATCH002'),
    ('hnm_business', 'PID-SHT002-001', '001', 'SHIRT-LIN-SAGE', 'SHIRT-LIN-SAGE-001', 879.45, 'SOLD', 'Sold in ORD-1007', NULL, 'BATCH003'),
    ('hnm_business', 'PID-SHT002-002', '002', 'SHIRT-LIN-SAGE', 'SHIRT-LIN-SAGE-002', 879.45, 'AVAILABLE', NULL, NULL, 'BATCH003'),
    ('hnm_business', 'PID-SCF001-001', '001', 'SCARF-SILK-PRT', 'SCARF-SILK-PRT-001', 714.45, 'RESERVED', 'Reserved for ORD-1008', NULL, 'BATCH003'),
    ('hnm_business', 'PID-SCF001-002', '002', 'SCARF-SILK-PRT', 'SCARF-SILK-PRT-002', 714.45, 'AVAILABLE', NULL, NULL, 'BATCH003');

-- orders (RETURN order ORD-1004 references ORD-1001, so ORD-1001 is inserted first)
INSERT INTO api.orders (business_id, order_id, customer_id, order_type, original_order_id, order_channel, order_coupon_code, order_coupon_discount, order_date_time, order_status, contain_documents, order_total_amount) VALUES
    ('hnm_business', 'ORD-1001', 'CUST001', 'STANDARD', NULL, 'WEBSITE', NULL, 0, '2026-11-02 09:10:00+05:30', 'DELIVERED', FALSE, 779),
    ('hnm_business', 'ORD-1002', 'CUST002', 'STANDARD', NULL, 'INSTAGRAM', 'FIRST15', 150, '2026-11-05 19:25:00+05:30', 'DISPATCHED', FALSE, 6998),
    ('hnm_business', 'ORD-1003', 'CUST003', 'STANDARD', NULL, 'WHATSAPP', NULL, 0, '2026-11-09 13:00:00+05:30', 'PLACED', FALSE, 2119),
    ('hnm_business', 'ORD-1004', 'CUST001', 'RETURN', 'ORD-1001', 'WEBSITE', NULL, 0, '2026-11-10 11:45:00+05:30', 'RETURN_INITIATED', FALSE, 699),
    ('hnm_business', 'ORD-1005', 'CUST004', 'ADHOC', NULL, 'STALL', NULL, 0, '2026-11-11 17:30:00+05:30', 'FULFILLED', FALSE, 999),
    ('hnm_business', 'ORD-1006', 'CUST002', 'STANDARD', NULL, 'FACEBOOK', NULL, 0, '2026-11-13 21:05:00+05:30', 'CONFIRMED', FALSE, 5149),
    ('hnm_business', 'ORD-1007', 'CUST006', 'STANDARD', NULL, 'WEBSITE', 'WINTER10', 200, '2026-11-16 08:50:00+05:30', 'OUT_FOR_DELIVERY', FALSE, 1993),
    ('hnm_business', 'ORD-1008', 'CUST007', 'STANDARD', NULL, 'INSTAGRAM', NULL, 0, '2026-11-19 14:15:00+05:30', 'CONFIRMED', FALSE, 1429),
    ('hnm_business', 'ORD-1009', 'CUST005', 'STANDARD', NULL, 'WEBSITE', NULL, 0, '2026-11-22 10:40:00+05:30', 'PACKED', FALSE, 1104),
    ('hnm_business', 'ORD-1010', 'CUST006', 'STANDARD', NULL, 'WHATSAPP', NULL, 0, '2026-11-24 18:00:00+05:30', 'CANCELLED', FALSE, 779);

-- order_addresses
INSERT INTO api.order_addresses (business_id, order_id, order_address_type, order_address_complete, order_address_landmark, order_address_pincode, order_address_city, order_address_state) VALUES
    ('hnm_business', 'ORD-1001', 'SHIPPING', '10, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1001', 'BILLING', '20, Residency Road, Bengaluru', NULL, '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1002', 'SHIPPING', '11, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1003', 'SHIPPING', '12, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1003', 'BILLING', '22, Residency Road, Bengaluru', NULL, '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1004', 'SHIPPING', '10, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1005', 'SHIPPING', '13, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1006', 'SHIPPING', '11, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1007', 'SHIPPING', '15, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1007', 'BILLING', '25, Residency Road, Bengaluru', NULL, '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1008', 'SHIPPING', '16, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1009', 'SHIPPING', '14, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1009', 'BILLING', '24, Residency Road, Bengaluru', NULL, '560001', 'Bengaluru', 'Karnataka'),
    ('hnm_business', 'ORD-1010', 'SHIPPING', '15, Lake View Apartments, Bengaluru', 'Near Metro Station', '560001', 'Bengaluru', 'Karnataka');

-- order_charges
INSERT INTO api.order_charges (business_id, order_id, order_delivery_charges, order_packing_charges, order_cod_charges, order_transaction_fee, order_goodies_charges) VALUES
    ('hnm_business', 'ORD-1001', 60, 20, 0, 0, 0),
    ('hnm_business', 'ORD-1002', 80, 20, 50, 0, 0),
    ('hnm_business', 'ORD-1003', 60, 20, 0, 15, 25),
    ('hnm_business', 'ORD-1004', 0, 0, 0, 0, 0),
    ('hnm_business', 'ORD-1005', 0, 0, 0, 0, 0),
    ('hnm_business', 'ORD-1006', 80, 20, 50, 0, 0),
    ('hnm_business', 'ORD-1007', 60, 20, 0, 15, 0),
    ('hnm_business', 'ORD-1008', 60, 20, 50, 0, 0),
    ('hnm_business', 'ORD-1009', 60, 20, 0, 0, 25),
    ('hnm_business', 'ORD-1010', 60, 20, 0, 0, 0);

-- order_delivery_details (pickup_address_id is looked up: it is a generated identity)
INSERT INTO api.order_delivery_details (business_id, order_id, order_tag, pickup_address_id, reseller_name, send_notification, verified_order) VALUES
    ('hnm_business', 'ORD-1001', 'web', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1002', 'insta', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Main Warehouse'), 'Trend Trove', TRUE, TRUE),
    ('hnm_business', 'ORD-1003', 'wa', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'City Store'), NULL, TRUE, FALSE),
    ('hnm_business', 'ORD-1004', 'return', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Returns Hub'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1005', 'stall', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'City Store'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1006', 'fb', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1007', 'web', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1008', 'insta', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'City Store'), 'Trend Trove', TRUE, TRUE),
    ('hnm_business', 'ORD-1009', 'web', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'Main Warehouse'), NULL, TRUE, TRUE),
    ('hnm_business', 'ORD-1010', 'wa', (SELECT pickup_address_id FROM api.pickup_addresses WHERE business_id = 'hnm_business' AND pickup_address_name = 'City Store'), NULL, TRUE, TRUE);

-- order_items (order_item_net_price is generated)
INSERT INTO api.order_items (business_id, order_id, product_sku, product_master_sku, order_item_price, order_item_discount) VALUES
    ('hnm_business', 'ORD-1001', 'TEE-OVR-WHT', 'TEE-OVR-WHT-001', 799, 100),
    ('hnm_business', 'ORD-1002', 'JACKET-PUF-BLK', 'JACKET-PUF-BLK-001', 4999, 0),
    ('hnm_business', 'ORD-1002', 'JEANS-SLM-BLU', 'JEANS-SLM-BLU-001', 2299, 300),
    ('hnm_business', 'ORD-1003', 'JEANS-SLM-BLU', 'JEANS-SLM-BLU-003', 2299, 300),
    ('hnm_business', 'ORD-1004', 'TEE-OVR-WHT', 'TEE-OVR-WHT-001', 799, 100),
    ('hnm_business', 'ORD-1005', 'TOTE-CNV', 'TOTE-CNV-001', 999, 0),
    ('hnm_business', 'ORD-1006', 'JACKET-PUF-BLK', 'JACKET-PUF-BLK-002', 4999, 0),
    ('hnm_business', 'ORD-1007', 'TEE-OVR-WHT', 'TEE-OVR-WHT-002', 799, 100),
    ('hnm_business', 'ORD-1007', 'SHIRT-LIN-SAGE', 'SHIRT-LIN-SAGE-001', 1599, 200),
    ('hnm_business', 'ORD-1008', 'SCARF-SILK-PRT', 'SCARF-SILK-PRT-001', 1299, 0),
    ('hnm_business', 'ORD-1009', 'TOTE-CNV', 'TOTE-CNV-002', 999, 0),
    ('hnm_business', 'ORD-1010', 'TEE-OVR-WHT', 'TEE-OVR-WHT-003', 799, 100);

-- order_payments
INSERT INTO api.order_payments (business_id, order_id, order_payment_type, order_payment_method, order_payment_partial_cod, order_payment_paid_amount, order_payment_pending_amount, order_payment_status) VALUES
    ('hnm_business', 'ORD-1001', 'PREPAID', 'UPI', FALSE, 779, 0, 'PAID'),
    ('hnm_business', 'ORD-1002', 'COD', 'COD', FALSE, 0, 6998, 'PENDING'),
    ('hnm_business', 'ORD-1003', 'PREPAID', 'CREDIT_CARD', FALSE, 2119, 0, 'PAID'),
    ('hnm_business', 'ORD-1004', 'PREPAID', 'UPI', FALSE, 699, 0, 'REFUNDED'),
    ('hnm_business', 'ORD-1005', 'PREPAID', 'CASH', FALSE, 999, 0, 'PAID'),
    ('hnm_business', 'ORD-1006', 'COD', 'COD', TRUE, 200, 4949, 'OUTSTANDING'),
    ('hnm_business', 'ORD-1007', 'PREPAID', 'DEBIT_CARD', FALSE, 1993, 0, 'PAID'),
    ('hnm_business', 'ORD-1008', 'COD', 'COD', FALSE, 0, 1429, 'PENDING'),
    ('hnm_business', 'ORD-1009', 'PREPAID', 'UPI', FALSE, 1104, 0, 'PAID'),
    ('hnm_business', 'ORD-1010', 'PREPAID', 'UPI', FALSE, 779, 0, 'REFUNDED');

COMMIT;

-- ============================================================================
-- VERIFY BUSINESS ISOLATION (run after loading)
--
-- 1. Superuser view (RLS bypassed): rows per business, expect 3 businesses.
--      SELECT business_id, count(*) FROM api.customers GROUP BY 1 ORDER BY 1;
--
-- 2. Act as PostgREST would, for one business (expect only that business's rows):
--      BEGIN;
--      SET LOCAL ROLE authenticated;
--      SELECT set_config('request.jwt.claims', '{"business_id":"hnm_business"}', true);
--      SELECT business_id, customer_id, customer_first_name FROM api.customers ORDER BY 2;
--      ROLLBACK;
--
-- 3. Via PostgREST with the app's token (BUSINESS_ID in .env selects the tenant):
--      GET /customers  -> only that business's 5 customers
-- ============================================================================
