-- Clean, analysis-ready views (no BI tool should touch raw tables directly)

CREATE OR REPLACE VIEW cohort_engine.v_orders_clean AS
SELECT
  o.order_id,
  o.customer_id,
  o.order_ts,
  date_trunc('month', o.order_ts)::date AS order_month,
  o.order_status,
  CASE WHEN o.order_status = 'completed' THEN 1 ELSE 0 END AS is_completed
FROM cohort_engine.orders o;

CREATE OR REPLACE VIEW cohort_engine.v_order_revenue AS
SELECT
  oi.order_id,
  SUM(oi.quantity * (oi.unit_price - oi.discount))::numeric(12,2) AS gross_revenue
FROM cohort_engine.order_items oi
GROUP BY 1;

CREATE OR REPLACE VIEW cohort_engine.v_transactions_clean AS
SELECT
  t.transaction_id,
  t.order_id,
  t.customer_id,
  t.transaction_ts,
  date_trunc('month', t.transaction_ts)::date AS tx_month,
  t.amount,
  t.tx_type,
  t.payment_method
FROM cohort_engine.transactions t;

-- One row per order with revenue + completion flag
CREATE OR REPLACE VIEW cohort_engine.v_orders_fact AS
SELECT
  o.order_id,
  o.customer_id,
  o.order_ts,
  o.order_month,
  o.order_status,
  o.is_completed,
  COALESCE(r.gross_revenue, 0)::numeric(12,2) AS order_revenue
FROM cohort_engine.v_orders_clean o
LEFT JOIN cohort_engine.v_order_revenue r USING (order_id);

-- Customer-level monthly summary (for cohorts + rolling metrics later)
CREATE OR REPLACE VIEW cohort_engine.v_customer_monthly AS
SELECT
  c.customer_id,
  date_trunc('month', c.signup_ts)::date AS cohort_month,
  f.order_month,
  COUNT(*) FILTER (WHERE f.is_completed = 1) AS completed_orders,
  SUM(f.order_revenue) FILTER (WHERE f.is_completed = 1)::numeric(12,2) AS revenue
FROM cohort_engine.customers c
LEFT JOIN cohort_engine.v_orders_fact f
  ON f.customer_id = c.customer_id
GROUP BY 1,2,3;
