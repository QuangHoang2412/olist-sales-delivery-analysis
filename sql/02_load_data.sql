-- =====================================================================
-- 02_load_data.sql
-- Purpose : Load the 9 Olist CSV files into the raw tables
-- Run in  : SQL Shell (psql)  ->  \i 'C:/olist_data/02_load_data.sql'
--           (\copy is a psql command, it does NOT work inside DBeaver)
-- Before  : Put all 9 CSV files AND this script in C:\olist_data\
--           If your folder is different, replace C:/olist_data/ below.
--           Use forward slashes / in paths, even on Windows.
-- =====================================================================

\encoding UTF8

\copy raw.orders               FROM 'C:/olist_data/olist_orders_dataset.csv'               WITH (FORMAT csv, HEADER true)
\copy raw.customers            FROM 'C:/olist_data/olist_customers_dataset.csv'            WITH (FORMAT csv, HEADER true)
\copy raw.order_items          FROM 'C:/olist_data/olist_order_items_dataset.csv'          WITH (FORMAT csv, HEADER true)
\copy raw.order_payments       FROM 'C:/olist_data/olist_order_payments_dataset.csv'       WITH (FORMAT csv, HEADER true)
\copy raw.order_reviews        FROM 'C:/olist_data/olist_order_reviews_dataset.csv'        WITH (FORMAT csv, HEADER true)
\copy raw.products             FROM 'C:/olist_data/olist_products_dataset.csv'             WITH (FORMAT csv, HEADER true)
\copy raw.sellers              FROM 'C:/olist_data/olist_sellers_dataset.csv'              WITH (FORMAT csv, HEADER true)
\copy raw.category_translation FROM 'C:/olist_data/product_category_name_translation.csv'  WITH (FORMAT csv, HEADER true)
\copy raw.geolocation          FROM 'C:/olist_data/olist_geolocation_dataset.csv'          WITH (FORMAT csv, HEADER true)

-- Each line above should print "COPY <number>". Compare with 03_check_load.sql.
