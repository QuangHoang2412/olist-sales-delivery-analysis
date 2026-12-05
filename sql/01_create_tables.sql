-- =====================================================================
-- 01_create_tables.sql
-- Purpose : Create the 9 raw tables of the Olist Brazilian E-Commerce dataset
-- Run in  : DBeaver, connected to database "olist" (see README step 2)
-- Note    : "raw" schema = data exactly as in the CSV files, no cleaning yet.
--           Cleaning happens later in views (schema "clean").
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.order_reviews, raw.order_payments, raw.order_items,
                     raw.orders, raw.customers, raw.sellers, raw.products,
                     raw.category_translation, raw.geolocation CASCADE;

-- One row per order (99,441 rows expected)
CREATE TABLE raw.orders (
    order_id                       TEXT PRIMARY KEY,
    customer_id                    TEXT,
    order_status                   TEXT,
    order_purchase_timestamp       TIMESTAMP,
    order_approved_at              TIMESTAMP,
    order_delivered_carrier_date   TIMESTAMP,
    order_delivered_customer_date  TIMESTAMP,
    order_estimated_delivery_date  TIMESTAMP
);

-- One row per customer_id. NOTE: customer_id is per ORDER;
-- customer_unique_id identifies the real person (important for repeat-purchase analysis).
CREATE TABLE raw.customers (
    customer_id               TEXT PRIMARY KEY,
    customer_unique_id        TEXT,
    customer_zip_code_prefix  TEXT,      -- TEXT, not INT: keeps leading zeros
    customer_city             TEXT,
    customer_state            TEXT
);

-- One row per product line inside an order (an order can have several items)
CREATE TABLE raw.order_items (
    order_id             TEXT,
    order_item_id        INT,
    product_id           TEXT,
    seller_id            TEXT,
    shipping_limit_date  TIMESTAMP,
    price                NUMERIC(10,2),
    freight_value        NUMERIC(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

-- One row per payment (an order can be paid in several parts)
CREATE TABLE raw.order_payments (
    order_id              TEXT,
    payment_sequential    INT,
    payment_type          TEXT,
    payment_installments  INT,
    payment_value         NUMERIC(10,2)
);

-- No primary key on purpose: review_id is NOT unique in the source data
CREATE TABLE raw.order_reviews (
    review_id                TEXT,
    order_id                 TEXT,
    review_score             INT,
    review_comment_title     TEXT,
    review_comment_message   TEXT,
    review_creation_date     TIMESTAMP,
    review_answer_timestamp  TIMESTAMP
);

CREATE TABLE raw.products (
    product_id                  TEXT PRIMARY KEY,
    product_category_name       TEXT,
    product_name_lenght         INT,     -- spelling "lenght" is from the source file
    product_description_lenght  INT,
    product_photos_qty          INT,
    product_weight_g            INT,
    product_length_cm           INT,
    product_height_cm           INT,
    product_width_cm            INT
);

CREATE TABLE raw.sellers (
    seller_id               TEXT PRIMARY KEY,
    seller_zip_code_prefix  TEXT,
    seller_city             TEXT,
    seller_state            TEXT
);

-- Portuguese -> English category names
CREATE TABLE raw.category_translation (
    product_category_name          TEXT PRIMARY KEY,
    product_category_name_english  TEXT
);

-- Zip code -> lat/lng (many rows per zip code; only needed for maps)
CREATE TABLE raw.geolocation (
    geolocation_zip_code_prefix  TEXT,
    geolocation_lat              NUMERIC(12,8),
    geolocation_lng              NUMERIC(12,8),
    geolocation_city             TEXT,
    geolocation_state            TEXT
);
