-- Lifetime Value (LTV) by cohort
-- Monthly + cumulative + per-customer averages

DROP TABLE IF EXISTS cohort_engine.cohort_ltv;
CREATE TABLE cohort_engine.cohort_ltv AS
WITH revenue_by_month AS (
  SELECT
    date_trunc('month', c.signup_ts)::date AS cohort_month,
    date_trunc('month', f.order_ts)::date AS order_month,
    SUM(f.order_revenue) AS revenue
  FROM cohort_engine.customers c
  JOIN cohort_engine.v_orders_fact f
    ON f.customer_id = c.customer_id
   AND f.is_completed = 1
  GROUP BY 1,2
),
indexed AS (
  SELECT
    cohort_month,
    order_month,
    ((EXTRACT(YEAR FROM order_month) - EXTRACT(YEAR FROM cohort_month)) * 12
      + (EXTRACT(MONTH FROM order_month) - EXTRACT(MONTH FROM cohort_month)))::int
      AS month_index,
    revenue
  FROM revenue_by_month
),
cohort_sizes AS (
  SELECT
    date_trunc('month', signup_ts)::date AS cohort_month,
    COUNT(*) AS cohort_size
  FROM cohort_engine.customers
  GROUP BY 1
)
SELECT
  i.cohort_month,
  i.month_index,
  SUM(i.revenue) AS monthly_revenue,
  SUM(SUM(i.revenue)) OVER (
    PARTITION BY i.cohort_month
    ORDER BY i.month_index
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
  ) AS cumulative_revenue,
  cs.cohort_size,
  ROUND(
    SUM(SUM(i.revenue)) OVER (
      PARTITION BY i.cohort_month
      ORDER BY i.month_index
      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) / NULLIF(cs.cohort_size,0),
    2
  ) AS ltv_per_customer
FROM indexed i
JOIN cohort_sizes cs USING (cohort_month)
WHERE i.month_index >= 0
GROUP BY 1,2,cs.cohort_size
ORDER BY 1,2;

CREATE INDEX ON cohort_engine.cohort_ltv (cohort_month, month_index);

-- Curve-friendly subset (0..12 months)
DROP TABLE IF EXISTS cohort_engine.cohort_ltv_curves;
CREATE TABLE cohort_engine.cohort_ltv_curves AS
SELECT
  cohort_month,
  month_index,
  ltv_per_customer
FROM cohort_engine.cohort_ltv
WHERE month_index BETWEEN 0 AND 12
ORDER BY cohort_month, month_index;

CREATE INDEX ON cohort_engine.cohort_ltv_curves (cohort_month, month_index);
