-- Resume Project 2: Cohorts + retention + repeat + churn
-- Safe month indexing (no age() weirdness)

-- 1) Cohort retention (matrix-ready)
DROP TABLE IF EXISTS cohort_engine.cohort_retention;
CREATE TABLE cohort_engine.cohort_retention AS
WITH cohort_sizes AS (
  SELECT
    date_trunc('month', signup_ts)::date AS cohort_month,
    COUNT(*) AS cohort_size
  FROM cohort_engine.customers
  GROUP BY 1
),
activity AS (
  SELECT
    date_trunc('month', c.signup_ts)::date AS cohort_month,
    date_trunc('month', o.order_ts)::date AS order_month,
    COUNT(DISTINCT c.customer_id) AS active_customers
  FROM cohort_engine.customers c
  JOIN cohort_engine.v_orders_fact o
    ON o.customer_id = c.customer_id
   AND o.is_completed = 1
  GROUP BY 1,2
),
indexed AS (
  SELECT
    a.cohort_month,
    a.order_month,
    ((EXTRACT(YEAR FROM a.order_month) - EXTRACT(YEAR FROM a.cohort_month)) * 12
      + (EXTRACT(MONTH FROM a.order_month) - EXTRACT(MONTH FROM a.cohort_month)))::int AS month_index,
    a.active_customers
  FROM activity a
)
SELECT
  i.cohort_month,
  i.month_index,
  i.active_customers,
  cs.cohort_size,
  ROUND((i.active_customers::numeric / NULLIF(cs.cohort_size,0)) * 100, 2) AS retention_pct
FROM indexed i
JOIN cohort_sizes cs USING (cohort_month)
WHERE i.month_index >= 0;

CREATE INDEX ON cohort_engine.cohort_retention (cohort_month, month_index);

-- 2) Curve-friendly subset (0..12)
DROP TABLE IF EXISTS cohort_engine.cohort_curves;
CREATE TABLE cohort_engine.cohort_curves AS
SELECT cohort_month, month_index, retention_pct
FROM cohort_engine.cohort_retention
WHERE month_index BETWEEN 0 AND 12
ORDER BY cohort_month, month_index;

CREATE INDEX ON cohort_engine.cohort_curves (cohort_month, month_index);

-- 3) Repeat purchase rate + time to 2nd completed order
DROP TABLE IF EXISTS cohort_engine.repeat_purchase;
CREATE TABLE cohort_engine.repeat_purchase AS
WITH completed AS (
  SELECT
    customer_id,
    order_id,
    order_ts,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_ts) AS rn
  FROM cohort_engine.v_orders_fact
  WHERE is_completed = 1
),
per_customer AS (
  SELECT
    customer_id,
    MIN(order_ts) FILTER (WHERE rn = 1) AS first_order_ts,
    MIN(order_ts) FILTER (WHERE rn = 2) AS second_order_ts,
    COUNT(*) AS completed_order_count
  FROM completed
  GROUP BY 1
)
SELECT
  c.customer_id,
  date_trunc('month', c.signup_ts)::date AS cohort_month,
  COALESCE(p.completed_order_count, 0) AS completed_order_count,
  CASE WHEN COALESCE(p.completed_order_count, 0) >= 2 THEN 1 ELSE 0 END AS is_repeat_buyer,
  CASE
    WHEN p.second_order_ts IS NOT NULL THEN (p.second_order_ts::date - p.first_order_ts::date)
    ELSE NULL
  END AS days_to_second_order
FROM cohort_engine.customers c
LEFT JOIN per_customer p USING (customer_id);

CREATE INDEX ON cohort_engine.repeat_purchase (cohort_month);

-- 4) Churn flags (90d inactivity from last completed order vs dataset max order)
DROP TABLE IF EXISTS cohort_engine.churn_flags;
CREATE TABLE cohort_engine.churn_flags AS
WITH last_order AS (
  SELECT
    customer_id,
    MAX(order_ts) AS last_completed_order_ts
  FROM cohort_engine.v_orders_fact
  WHERE is_completed = 1
  GROUP BY 1
),
max_ts AS (
  SELECT MAX(order_ts) AS max_order_ts
  FROM cohort_engine.v_orders_fact
)
SELECT
  c.customer_id,
  date_trunc('month', c.signup_ts)::date AS cohort_month,
  lo.last_completed_order_ts,
  CASE
    WHEN lo.last_completed_order_ts IS NULL THEN 'never_purchased'
    WHEN lo.last_completed_order_ts < (SELECT max_order_ts FROM max_ts) - INTERVAL '90 days' THEN 'churned_90d'
    ELSE 'active'
  END AS churn_status
FROM cohort_engine.customers c
LEFT JOIN last_order lo USING (customer_id);

CREATE INDEX ON cohort_engine.churn_flags (cohort_month, churn_status);
