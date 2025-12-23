DROP SCHEMA IF EXISTS cohort_engine CASCADE;
CREATE SCHEMA cohort_engine;

CREATE TABLE cohort_engine.customers (
  customer_id      BIGINT PRIMARY KEY,
  email            TEXT UNIQUE,
  first_name       TEXT,
  last_name        TEXT,
  signup_ts        TIMESTAMP NOT NULL,
  country          TEXT,
  city             TEXT,
  acquisition_channel TEXT
);

CREATE TABLE cohort_engine.products (
  product_id   BIGINT PRIMARY KEY,
  sku          TEXT UNIQUE,
  product_name TEXT NOT NULL,
  category     TEXT,
  unit_price   NUMERIC(12,2) NOT NULL
);

CREATE TABLE cohort_engine.orders (
  order_id     BIGINT PRIMARY KEY,
  customer_id  BIGINT NOT NULL REFERENCES cohort_engine.customers(customer_id),
  order_ts     TIMESTAMP NOT NULL,
  order_status TEXT NOT NULL,
  currency     TEXT NOT NULL DEFAULT 'GBP'
);

CREATE TABLE cohort_engine.order_items (
  order_item_id BIGINT PRIMARY KEY,
  order_id      BIGINT NOT NULL REFERENCES cohort_engine.orders(order_id),
  product_id    BIGINT NOT NULL REFERENCES cohort_engine.products(product_id),
  quantity      INT NOT NULL CHECK (quantity > 0),
  unit_price    NUMERIC(12,2) NOT NULL,
  discount      NUMERIC(12,2) NOT NULL DEFAULT 0
);

CREATE TABLE cohort_engine.transactions (
  transaction_id BIGINT PRIMARY KEY,
  order_id       BIGINT NOT NULL REFERENCES cohort_engine.orders(order_id),
  customer_id    BIGINT NOT NULL REFERENCES cohort_engine.customers(customer_id),
  transaction_ts TIMESTAMP NOT NULL,
  amount         NUMERIC(12,2) NOT NULL,
  tx_type        TEXT NOT NULL,
  payment_method TEXT
);

CREATE INDEX idx_customers_signup_month
  ON cohort_engine.customers (date_trunc('month', signup_ts));

CREATE INDEX idx_orders_customer_ts
  ON cohort_engine.orders (customer_id, order_ts);

CREATE INDEX idx_tx_customer_ts
  ON cohort_engine.transactions (customer_id, transaction_ts);

CREATE INDEX idx_items_order
  ON cohort_engine.order_items (order_id);

