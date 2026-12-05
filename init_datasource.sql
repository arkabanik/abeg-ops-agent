-- ============================================================================
-- ABEG Ops database schema — multi-business edition
-- PostgreSQL 15+
--
-- Recreates the business data schema for a fresh app_db database.
-- All business-owned records carry business_id. Natural identifiers are
-- unique within a business, not globally.
--
-- IMPORTANT:
--   1. This file is for a NEW / EMPTY app_db database.
--   2. It intentionally does not drop databases or volumes.
--   3. RLS policies read business_id from PostgREST's verified JWT claims.
--      PostgREST JWT signing/verification and request forwarding must be
--      configured before enabling application traffic with RLS.
-- ============================================================================

CREATE SCHEMA IF NOT EXISTS api;
CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA public;

-- ---------------------------------------------------------------------------
-- ENUM TYPES
-- ---------------------------------------------------------------------------
CREATE TYPE api.currency_code_enum AS ENUM ('INR');
CREATE TYPE api.vendor_status_enum AS ENUM ('ACTIVE','INACTIVE');
CREATE TYPE api.customer_status_enum AS ENUM ('ACTIVE','INACTIVE','BLOCKED');
CREATE TYPE api.customer_type_code_enum AS ENUM ('RC','MC','EC');
CREATE TYPE api.customer_type_enum AS ENUM ('Retail','Media','Ecomm');
CREATE TYPE api.batch_status_enum AS ENUM ('PLACED','SHIPPED','RECEIVED','CONFIRMED');
CREATE TYPE api.product_status_enum AS ENUM ('DRAFT','OFFLINE','PUBLISHED');
CREATE TYPE api.product_item_status_enum AS ENUM ('AVAILABLE','RESERVED','SOLD','RETURNED','REJECTED');
CREATE TYPE api.product_media_type_enum AS ENUM ('JPG','PNG','WEBP','MP4');
CREATE TYPE api.order_type_enum AS ENUM ('STANDARD','RETURN','ADHOC');
CREATE TYPE api.order_channel_enum AS ENUM ('WEBSITE','INSTAGRAM','WHATSAPP','FACEBOOK','RETAIL','STALL');
CREATE TYPE api.order_status_enum AS ENUM ('PLACED','CONFIRMED','PACKED','DISPATCHED','OUT_FOR_DELIVERY','DELIVERED','FULFILLED','CANCELLED','RETURN_INITIATED','REPLACEMENT_INITIATED');
CREATE TYPE api.order_address_type_enum AS ENUM ('SHIPPING','BILLING');
CREATE TYPE api.order_payment_type_enum AS ENUM ('PREPAID','COD');
CREATE TYPE api.order_payment_method_enum AS ENUM ('DEBIT_CARD','CREDIT_CARD','UPI','COD','CASH');
CREATE TYPE api.order_payment_status_enum AS ENUM ('PAID','PENDING','FAILED','REFUNDED','OUTSTANDING');

-- ---------------------------------------------------------------------------
-- BUSINESS DIRECTORY
-- ---------------------------------------------------------------------------
CREATE TABLE api.businesses (
    business_id       text PRIMARY KEY,
    business_name     varchar(200) NOT NULL,
    business_status   varchar(20) NOT NULL DEFAULT 'ACTIVE'
                      CHECK (business_status IN ('ACTIVE','INACTIVE')),
    _creation_date    timestamptz(6) NOT NULL DEFAULT now()
);

INSERT INTO api.businesses (business_id, business_name)
VALUES ('default_business', 'Default Business');

-- ---------------------------------------------------------------------------
-- PICKUP ADDRESSES
-- ---------------------------------------------------------------------------
CREATE TABLE api.pickup_addresses (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    pickup_address_id integer GENERATED ALWAYS AS IDENTITY,
    pickup_address_name varchar(200) NOT NULL,
    pickup_address_complete varchar(500) NOT NULL,
    pickup_address_pincode varchar(10) NOT NULL,
    pickup_address_city varchar(100) NOT NULL,
    pickup_address_state varchar(100) NOT NULL,
    pickup_address_country varchar(100) NOT NULL DEFAULT 'India',
    pickup_address_phone varchar(15),
    pickup_address_is_active boolean NOT NULL DEFAULT TRUE,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_pickup_address_business_id UNIQUE (business_id, pickup_address_id)
);
CREATE INDEX ix_pickup_addresses_business ON api.pickup_addresses(business_id);
CREATE INDEX ix_pickup_addresses_expiry ON api.pickup_addresses(_expiry_date);

-- ---------------------------------------------------------------------------
-- VENDORS
-- ---------------------------------------------------------------------------
CREATE TABLE api.vendors (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    vendor_id varchar(15) NOT NULL,
    vendor_name varchar(200) NOT NULL,
    vendor_code varchar(10) NOT NULL,
    vendor_city varchar(100),
    vendor_state varchar(100),
    vendor_country varchar(100) NOT NULL DEFAULT 'India',
    vendor_gstin varchar(15),
    vendor_status api.vendor_status_enum NOT NULL DEFAULT 'ACTIVE',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_vendors_business_vendor UNIQUE (business_id, vendor_id),
    CONSTRAINT uq_vendors_business_code_expiry UNIQUE (business_id, vendor_code, _expiry_date)
);
CREATE INDEX ix_vendors_business ON api.vendors(business_id);
CREATE INDEX ix_vendors_expiry ON api.vendors(_expiry_date);

-- ---------------------------------------------------------------------------
-- VENDOR PII
-- ---------------------------------------------------------------------------
CREATE TABLE api.vendor_pii (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    vendor_id varchar(15) NOT NULL,
    vendor_address varchar(300),
    vendor_pincode varchar(10),
    vendor_contact_name varchar(200),
    vendor_contact_phone varchar(15),
    vendor_alternate_number varchar(15),
    vendor_contact_email public.citext,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_vendor_pii_business_vendor_expiry UNIQUE (business_id, vendor_id, _expiry_date),
    CONSTRAINT fk_vendor_pii_vendor FOREIGN KEY (business_id, vendor_id)
        REFERENCES api.vendors (business_id, vendor_id) ON UPDATE CASCADE,
    CONSTRAINT ck_vendor_pii_email_len CHECK (char_length(vendor_contact_email) <= 255)
);
CREATE INDEX ix_vendor_pii_business ON api.vendor_pii(business_id);
CREATE INDEX ix_vendor_pii_expiry ON api.vendor_pii(_expiry_date);

-- ---------------------------------------------------------------------------
-- CUSTOMERS
-- ---------------------------------------------------------------------------
CREATE TABLE api.customers (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    customer_id varchar(15) NOT NULL,
    customer_first_name varchar(100) NOT NULL,
    customer_last_name varchar(100),
    customer_status api.customer_status_enum NOT NULL DEFAULT 'ACTIVE',
    customer_type_code api.customer_type_code_enum,
    customer_type api.customer_type_enum,
    customer_joining_date date NOT NULL DEFAULT CURRENT_DATE,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_customers_business_customer UNIQUE (business_id, customer_id),
    CONSTRAINT ck_customers_type_match CHECK (
        (customer_type_code IS NULL AND customer_type IS NULL)
        OR (customer_type_code = 'RC' AND customer_type = 'Retail')
        OR (customer_type_code = 'MC' AND customer_type = 'Media')
        OR (customer_type_code = 'EC' AND customer_type = 'Ecomm')
    )
);
CREATE INDEX ix_customers_business ON api.customers(business_id);
CREATE INDEX ix_customers_expiry ON api.customers(_expiry_date);

-- ---------------------------------------------------------------------------
-- CUSTOMER PII
-- ---------------------------------------------------------------------------
CREATE TABLE api.customer_pii (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    customer_id varchar(15) NOT NULL,
    customer_phone_number varchar(15),
    customer_alt_phone_number varchar(15),
    customer_email public.citext,
    customer_date_of_birth date,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_customer_pii_business_customer_expiry UNIQUE (business_id, customer_id, _expiry_date),
    CONSTRAINT uq_customer_pii_business_phone UNIQUE (business_id, customer_phone_number, _expiry_date),
    CONSTRAINT uq_customer_pii_business_email UNIQUE (business_id, customer_email, _expiry_date),
    CONSTRAINT fk_customer_pii_customer FOREIGN KEY (business_id, customer_id)
        REFERENCES api.customers (business_id, customer_id) ON UPDATE CASCADE,
    CONSTRAINT ck_customer_pii_email_len CHECK (char_length(customer_email) <= 255)
);
CREATE INDEX ix_customer_pii_business ON api.customer_pii(business_id);
CREATE INDEX ix_customer_pii_expiry ON api.customer_pii(_expiry_date);

-- ---------------------------------------------------------------------------
-- BATCHES
-- ---------------------------------------------------------------------------
CREATE TABLE api.batches (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    batch_id varchar(15) NOT NULL,
    vendor_id varchar(15) NOT NULL,
    batch_order_date date,
    batch_received_date date,
    batch_status api.batch_status_enum NOT NULL DEFAULT 'PLACED',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_batches_business_batch UNIQUE (business_id, batch_id),
    CONSTRAINT fk_batches_vendor FOREIGN KEY (business_id, vendor_id)
        REFERENCES api.vendors (business_id, vendor_id) ON UPDATE CASCADE
);
CREATE INDEX ix_batches_business ON api.batches(business_id);
CREATE INDEX ix_batches_vendor ON api.batches(business_id, vendor_id);
CREATE INDEX ix_batches_expiry ON api.batches(_expiry_date);

-- ---------------------------------------------------------------------------
-- PRODUCTS
-- ---------------------------------------------------------------------------
CREATE TABLE api.products (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    product_name varchar(200),
    product_code varchar(20) NOT NULL,
    product_sku varchar(100) NOT NULL,
    product_master_qr_code varchar(255),
    product_type varchar(100),
    product_type_code varchar(10),
    product_attribute_json jsonb,
    product_sell_price numeric(12,2) NOT NULL DEFAULT 0.00,
    product_sell_price_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    product_price_category_code varchar(10),
    product_discount_code varchar(50),
    product_discount_amount numeric(12,2) NOT NULL DEFAULT 0.00,
    product_discount_amount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    product_status api.product_status_enum NOT NULL DEFAULT 'DRAFT',
    product_description text,
    product_hsn_code varchar(8),
    product_tax_rate numeric(5,2),
    vendor_id varchar(15) NOT NULL,
    vendor_code varchar(10) NOT NULL,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_products_business_sku UNIQUE (business_id, product_sku),
    CONSTRAINT fk_products_vendor FOREIGN KEY (business_id, vendor_id)
        REFERENCES api.vendors (business_id, vendor_id) ON UPDATE CASCADE,
    CONSTRAINT ck_products_sell_price CHECK (product_sell_price >= 0),
    CONSTRAINT ck_products_discount CHECK (product_discount_amount >= 0 AND product_discount_amount <= product_sell_price),
    CONSTRAINT ck_products_tax_rate CHECK (product_tax_rate IS NULL OR product_tax_rate BETWEEN 0 AND 100)
);
CREATE INDEX ix_products_business ON api.products(business_id);
CREATE INDEX ix_products_vendor ON api.products(business_id, vendor_id);
CREATE INDEX ix_products_status ON api.products(business_id, product_status);
CREATE INDEX ix_products_expiry ON api.products(_expiry_date);

-- ---------------------------------------------------------------------------
-- PRODUCT MEDIA
-- ---------------------------------------------------------------------------
CREATE TABLE api.product_media (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    product_sku varchar(100) NOT NULL,
    product_media_path varchar(255) NOT NULL DEFAULT '/assets/img/',
    product_media_filename varchar(255) NOT NULL,
    product_media_type api.product_media_type_enum NOT NULL,
    product_media_sort_order integer NOT NULL DEFAULT 0,
    product_media_is_primary boolean NOT NULL DEFAULT FALSE,
    product_media_alt_text varchar(255),
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_product_media_business_file UNIQUE (business_id, product_sku, product_media_path, product_media_filename),
    CONSTRAINT fk_product_media_product FOREIGN KEY (business_id, product_sku)
        REFERENCES api.products (business_id, product_sku) ON UPDATE CASCADE,
    CONSTRAINT ck_product_media_sort_order CHECK (product_media_sort_order BETWEEN 0 AND 65535)
);
CREATE UNIQUE INDEX uq_product_media_one_primary
    ON api.product_media (business_id, product_sku) WHERE product_media_is_primary;
CREATE INDEX ix_product_media_business_order
    ON api.product_media (business_id, product_sku, product_media_sort_order);

-- ---------------------------------------------------------------------------
-- PRODUCT ITEMS
-- ---------------------------------------------------------------------------
CREATE TABLE api.product_item (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    product_id varchar(100) NOT NULL,
    product_sl_number char(3) NOT NULL,
    product_sku varchar(100) NOT NULL,
    product_master_sku varchar(100) NOT NULL,
    product_buy_price numeric(12,2) NOT NULL DEFAULT 0.00,
    product_buy_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    product_item_status api.product_item_status_enum NOT NULL DEFAULT 'AVAILABLE',
    product_item_status_reason varchar(255),
    comment text,
    batch_id varchar(15) NOT NULL,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_product_item_business_master_sku UNIQUE (business_id, product_master_sku),
    CONSTRAINT uq_product_item_business_product_id_expiry UNIQUE (business_id, product_id, _expiry_date),
    CONSTRAINT fk_product_item_batch FOREIGN KEY (business_id, batch_id)
        REFERENCES api.batches (business_id, batch_id) ON UPDATE CASCADE,
    CONSTRAINT fk_product_item_product FOREIGN KEY (business_id, product_sku)
        REFERENCES api.products (business_id, product_sku) ON UPDATE CASCADE,
    CONSTRAINT ck_product_item_buy_price CHECK (product_buy_price >= 0)
);
COMMENT ON COLUMN api.product_item.product_item_status_reason IS 'why product_item_status last changed; not a note about the piece';
CREATE INDEX ix_product_item_business_sku ON api.product_item(business_id, product_sku);
CREATE INDEX ix_product_item_business_batch ON api.product_item(business_id, batch_id);
CREATE INDEX ix_product_item_business_status ON api.product_item(business_id, product_item_status);
CREATE INDEX ix_product_item_expiry ON api.product_item(_expiry_date);

-- ---------------------------------------------------------------------------
-- ORDERS
-- ---------------------------------------------------------------------------
CREATE TABLE api.orders (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    customer_id varchar(15) NOT NULL,
    order_type api.order_type_enum NOT NULL DEFAULT 'STANDARD',
    original_order_id varchar(30),
    order_channel api.order_channel_enum NOT NULL,
    order_coupon_code varchar(50),
    order_coupon_discount numeric(12,2) NOT NULL DEFAULT 0.00,
    order_coupon_discount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_date_time timestamptz(6) NOT NULL DEFAULT now(),
    order_status api.order_status_enum NOT NULL DEFAULT 'PLACED',
    contain_documents boolean NOT NULL DEFAULT FALSE,
    order_total_amount numeric(12,2),
    order_total_amount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_orders_business_order UNIQUE (business_id, order_id),
    CONSTRAINT fk_orders_customer FOREIGN KEY (business_id, customer_id)
        REFERENCES api.customers (business_id, customer_id) ON UPDATE CASCADE,
    CONSTRAINT fk_orders_original_order FOREIGN KEY (business_id, original_order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE,
    CONSTRAINT ck_orders_return_original CHECK ((order_type = 'RETURN') = (original_order_id IS NOT NULL)),
    CONSTRAINT ck_orders_not_self CHECK (original_order_id IS NULL OR original_order_id <> order_id),
    CONSTRAINT ck_orders_coupon_discount CHECK (order_coupon_discount >= 0),
    CONSTRAINT ck_orders_total CHECK (order_total_amount IS NULL OR order_total_amount >= 0)
);
COMMENT ON COLUMN api.orders.original_order_id IS 'RETURN orders only: the order this one reverses';
CREATE INDEX ix_orders_business_customer ON api.orders(business_id, customer_id);
CREATE INDEX ix_orders_business_status ON api.orders(business_id, order_status);
CREATE INDEX ix_orders_business_date ON api.orders(business_id, order_date_time);
CREATE INDEX ix_orders_expiry ON api.orders(_expiry_date);
CREATE INDEX ix_orders_business_original ON api.orders(business_id, original_order_id);

-- ---------------------------------------------------------------------------
-- ORDER ADDRESSES
-- ---------------------------------------------------------------------------
CREATE TABLE api.order_addresses (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    order_address_type api.order_address_type_enum NOT NULL,
    order_address_complete varchar(500) NOT NULL,
    order_address_landmark varchar(255),
    order_address_pincode varchar(10) NOT NULL,
    order_address_city varchar(100) NOT NULL,
    order_address_state varchar(100) NOT NULL,
    order_address_country varchar(100) NOT NULL DEFAULT 'India',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_order_addresses_business_type UNIQUE (business_id, order_id, order_address_type, _expiry_date),
    CONSTRAINT fk_order_addresses_order FOREIGN KEY (business_id, order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE
);
CREATE INDEX ix_order_addresses_business_pincode ON api.order_addresses(business_id, order_address_pincode);
CREATE INDEX ix_order_addresses_expiry ON api.order_addresses(_expiry_date);

-- ---------------------------------------------------------------------------
-- ORDER CHARGES
-- ---------------------------------------------------------------------------
CREATE TABLE api.order_charges (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    order_delivery_charges numeric(12,2) NOT NULL DEFAULT 0.00,
    order_delivery_charges_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_packing_charges numeric(12,2) NOT NULL DEFAULT 0.00,
    order_packing_charges_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_cod_charges numeric(12,2) NOT NULL DEFAULT 0.00,
    order_cod_charges_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_transaction_fee numeric(12,2) NOT NULL DEFAULT 0.00,
    order_transaction_fee_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_goodies_charges numeric(12,2) NOT NULL DEFAULT 0.00,
    order_goodies_charges_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_order_charges_business_order UNIQUE (business_id, order_id, _expiry_date),
    CONSTRAINT fk_order_charges_order FOREIGN KEY (business_id, order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE,
    CONSTRAINT ck_order_charges_non_negative CHECK (
        order_delivery_charges >= 0 AND order_packing_charges >= 0
        AND order_cod_charges >= 0 AND order_transaction_fee >= 0
        AND order_goodies_charges >= 0
    )
);
CREATE INDEX ix_order_charges_business ON api.order_charges(business_id);
CREATE INDEX ix_order_charges_expiry ON api.order_charges(_expiry_date);

-- ---------------------------------------------------------------------------
-- ORDER DELIVERY DETAILS
-- ---------------------------------------------------------------------------
CREATE TABLE api.order_delivery_details (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    order_tag varchar(50),
    pickup_address_id integer,
    reseller_name varchar(200),
    send_notification boolean NOT NULL DEFAULT TRUE,
    verified_order boolean NOT NULL DEFAULT FALSE,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_order_delivery_business_order UNIQUE (business_id, order_id, _expiry_date),
    CONSTRAINT fk_order_delivery_order FOREIGN KEY (business_id, order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE,
    CONSTRAINT fk_order_delivery_pickup FOREIGN KEY (business_id, pickup_address_id)
        REFERENCES api.pickup_addresses (business_id, pickup_address_id) ON UPDATE CASCADE
);
CREATE INDEX ix_order_delivery_business_pickup
    ON api.order_delivery_details(business_id, pickup_address_id);
CREATE INDEX ix_order_delivery_expiry ON api.order_delivery_details(_expiry_date);

-- ---------------------------------------------------------------------------
-- ORDER ITEMS
-- ---------------------------------------------------------------------------
CREATE TABLE api.order_items (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    product_sku varchar(100) NOT NULL,
    product_master_sku varchar(100),
    order_item_price numeric(12,2) NOT NULL DEFAULT 0.00,
    order_item_price_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_item_discount numeric(12,2) NOT NULL DEFAULT 0.00,
    order_item_discount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_item_net_price numeric(12,2) GENERATED ALWAYS AS (order_item_price - order_item_discount) STORED,
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT uq_order_items_business_line UNIQUE (business_id, order_id, product_master_sku, _expiry_date),
    CONSTRAINT fk_order_items_item FOREIGN KEY (business_id, product_master_sku)
        REFERENCES api.product_item (business_id, product_master_sku) ON UPDATE CASCADE,
    CONSTRAINT fk_order_items_order FOREIGN KEY (business_id, order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE,
    CONSTRAINT fk_order_items_sku FOREIGN KEY (business_id, product_sku)
        REFERENCES api.products (business_id, product_sku) ON UPDATE CASCADE,
    CONSTRAINT ck_order_items_amounts CHECK (
        order_item_price >= 0 AND order_item_discount >= 0
        AND order_item_discount <= order_item_price
    )
);
CREATE INDEX ix_order_items_business_product ON api.order_items(business_id, product_master_sku);
CREATE INDEX ix_order_items_expiry ON api.order_items(_expiry_date);
CREATE INDEX ix_order_items_business_sku ON api.order_items(business_id, product_sku);

-- ---------------------------------------------------------------------------
-- ORDER PAYMENTS
-- ---------------------------------------------------------------------------
CREATE TABLE api.order_payments (
    _id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    business_id text NOT NULL REFERENCES api.businesses(business_id),
    order_id varchar(30) NOT NULL,
    order_payment_type api.order_payment_type_enum NOT NULL,
    order_payment_method api.order_payment_method_enum NOT NULL,
    order_payment_partial_cod boolean NOT NULL DEFAULT FALSE,
    order_payment_paid_amount numeric(12,2) NOT NULL DEFAULT 0.00,
    order_payment_paid_amount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_payment_pending_amount numeric(12,2) NOT NULL DEFAULT 0.00,
    order_payment_pending_amount_currency api.currency_code_enum NOT NULL DEFAULT 'INR',
    order_payment_status api.order_payment_status_enum NOT NULL DEFAULT 'OUTSTANDING',
    _creation_date timestamptz(6) NOT NULL DEFAULT now(),
    _expiry_date timestamptz(6) NOT NULL DEFAULT '9999-12-01 00:00:00+00',
    CONSTRAINT fk_order_payments_order FOREIGN KEY (business_id, order_id)
        REFERENCES api.orders (business_id, order_id) ON UPDATE CASCADE,
    CONSTRAINT ck_order_payments_amounts CHECK (
        order_payment_paid_amount >= 0 AND order_payment_pending_amount >= 0
    ),
    CONSTRAINT ck_order_payments_cod_method CHECK (
        order_payment_method <> 'COD' OR order_payment_type = 'COD'
    ),
    CONSTRAINT ck_order_payments_partial_cod CHECK (
        NOT order_payment_partial_cod OR order_payment_type = 'COD'
    )
);
CREATE INDEX ix_order_payments_business_order ON api.order_payments(business_id, order_id);
CREATE INDEX ix_order_payments_business_status ON api.order_payments(business_id, order_payment_status);
CREATE INDEX ix_order_payments_expiry ON api.order_payments(_expiry_date);

-- ---------------------------------------------------------------------------
-- POSTGREST ROLE AND TABLE PRIVILEGES
-- RLS is enabled below. Grants alone do not bypass RLS.
-- ---------------------------------------------------------------------------

-- Create the roles used by PostgREST
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'web_anon'
    ) THEN
CREATE ROLE web_anon NOLOGIN;
END IF;

    IF NOT EXISTS (
        SELECT 1 FROM pg_roles WHERE rolname = 'authenticated'
    ) THEN
CREATE ROLE authenticated NOLOGIN;
END IF;
END
$$;

-- Allow both roles to access the API schema
GRANT USAGE ON SCHEMA api TO web_anon, authenticated;

-- Anonymous requests must not access business data
REVOKE ALL ON ALL TABLES IN SCHEMA api FROM web_anon;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA api FROM web_anon;

-- Authenticated requests can perform CRUD operations.
-- RLS policies below restrict access to the correct business.
GRANT SELECT, INSERT, UPDATE, DELETE
      ON ALL TABLES IN SCHEMA api
          TO authenticated;

GRANT USAGE, SELECT
             ON ALL SEQUENCES IN SCHEMA api
                 TO authenticated;

-- The businesses directory is not directly exposed through PostgREST.
REVOKE ALL ON api.businesses FROM web_anon, authenticated;

-- ---------------------------------------------------------------------------
-- ROW-LEVEL SECURITY
-- business_id is read from PostgREST's verified JWT claims.
-- Missing business_id claim => NULL => no rows are visible.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION api.current_business_id()
RETURNS text
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF(
        current_setting('request.jwt.claims', true)::jsonb ->> 'business_id',
        ''
    );
$$;

REVOKE ALL ON FUNCTION api.current_business_id() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION api.current_business_id() TO authenticated;

DO $$
DECLARE
    table_name text;
BEGIN
    FOREACH table_name IN ARRAY ARRAY[
        'pickup_addresses',
        'vendors',
        'vendor_pii',
        'customers',
        'customer_pii',
        'batches',
        'products',
        'product_media',
        'product_item',
        'orders',
        'order_addresses',
        'order_charges',
        'order_delivery_details',
        'order_items',
        'order_payments'
    ]
    LOOP
        EXECUTE format('ALTER TABLE api.%I ENABLE ROW LEVEL SECURITY', table_name);
        EXECUTE format(
            'CREATE POLICY business_isolation ON api.%I
             USING (business_id = api.current_business_id())
             WITH CHECK (business_id = api.current_business_id())',
            table_name
        );
    END LOOP;
END
$$;

-- Businesses are not exposed through the anonymous role. Business lookup and
-- membership authorization will be implemented in the application layer.
REVOKE ALL ON api.businesses FROM web_anon;

-- ============================================================================
-- END OF SCHEMA
--
-- No customer/order/product dummy rows are inserted in this file.
-- The default_business tenant row is created above. Seed data can be added
-- after the schema and business-context authentication are verified.
-- ============================================================================
