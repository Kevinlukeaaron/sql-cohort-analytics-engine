-- RFM Segmentation (Recency, Frequency, Monetary)
-- Recency: days since last completed order (relative to dataset max order date)
-- Frequency: number of completed orders
-- Monetary: total completed revenue

DROP TABLE IF EXISTS cohort_engine.rfm_customer;
CREATE TABLE cohort_engine.rfm_customer AS
WITH max_ts AS (
  SELECT MAX(order_ts) AS max_order_ts
  FROM cohort_engine.v_orders_fact
),
base AS (
  SELECT
    c.customer_id,
    date_trunc('month', c.signup_ts)::date AS cohort_month,
    MAX(f.order_ts) FILTER (WHERE f.is_completed = 1) AS last_order_ts,
    COUNT(*) FILTER (WHERE f.is_completed = 1) AS completed_orders,
    COALESCE(SUM(f.order_revenue) FILTER (WHERE f.is_completed = 1), 0)::numeric(12,2) AS total_revenue
  FROM cohort_engine.customers c
  LEFT JOIN cohort_engine.v_orders_fact f
    ON f.customer_id = c.customer_id
  GROUP BY 1,2
),
rfm AS (
  SELECT
    b.*,
    CASE
      WHEN b.last_order_ts IS NULL THEN NULL
      ELSE ( (SELECT max_order_ts FROM max_ts)::date - b.last_order_ts::date )
    END AS recency_days
  FROM base b
),
scored AS (
  SELECT
    r.*,
    -- Higher is better for Frequency & Monetary; lower is better for Recency
    NTILE(5) OVER (ORDER BY r.recency_days DESC NULLS LAST) AS r_score,
    NTILE(5) OVER (ORDER BY r.completed_orders ASC) AS f_score,
    NTILE(5) OVER (ORDER BY r.total_revenue ASC) AS m_score
  FROM rfm r
)
SELECT
  customer_id,
  cohort_month,
  recency_days,
  completed_orders,
  total_revenue,
  r_score, f_score, m_score,
  (r_score::text || f_score::text || m_score::text) AS rfm_code,
  CASE
    WHEN completed_orders = 0 THEN 'no_purchase'
    WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'champions'
    WHEN r_score >= 4 AND f_score >= 3 THEN 'loyal'
    WHEN r_score >= 4 AND f_score <= 2 THEN 'new_customers'
    WHEN r_score = 3 AND f_score >= 3 THEN 'potential_loyalists'
    WHEN r_score <= 2 AND f_score >= 4 THEN 'at_risk_high_value'
    WHEN r_score <= 2 AND f_score <= 2 THEN 'hibernating'
    ELSE 'needs_attention'
  END AS segment
FROM scored;

CREATE INDEX ON cohort_engine.rfm_customer (segment);
CREATE INDEX ON cohort_engine.rfm_customer (cohort_month);

-- Segment-level summary
DROP TABLE IF EXISTS cohort_engine.rfm_summary;
CREATE TABLE cohort_engine.rfm_summary AS
SELECT
  segment,
  COUNT(*) AS customers,
  ROUND(AVG(recency_days)::numeric, 2) AS avg_recency_days,
  ROUND(AVG(completed_orders)::numeric, 2) AS avg_completed_orders,
  ROUND(AVG(total_revenue)::numeric, 2) AS avg_total_revenue,
  SUM(total_revenue)::numeric(14,2) AS segment_revenue
FROM cohort_engine.rfm_customer
GROUP BY 1
ORDER BY segment_revenue DESC;

