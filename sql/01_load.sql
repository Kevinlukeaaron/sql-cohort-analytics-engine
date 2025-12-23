TRUNCATE TABLE
  cohort_engine.transactions,
  cohort_engine.order_items,
  cohort_engine.orders,
  cohort_engine.products,
  cohort_engine.customers
RESTART IDENTITY;

\copy cohort_engine.customers(customer_id,email,first_name,last_name,signup_ts,country,city,acquisition_channel) FROM 'data/raw/customers.csv' WITH (FORMAT csv, HEADER true);
\copy cohort_engine.products(product_id,sku,product_name,category,unit_price) FROM 'data/raw/products.csv' WITH (FORMAT csv, HEADER true);
\copy cohort_engine.orders(order_id,customer_id,order_ts,order_status,currency) FROM 'data/raw/orders.csv' WITH (FORMAT csv, HEADER true);
\copy cohort_engine.order_items(order_item_id,order_id,product_id,quantity,unit_price,discount) FROM 'data/raw/order_items.csv' WITH (FORMAT csv, HEADER true);
\copy cohort_engine.transactions(transaction_id,order_id,customer_id,transaction_ts,amount,tx_type,payment_method) FROM 'data/raw/transactions.csv' WITH (FORMAT csv, HEADER true);
