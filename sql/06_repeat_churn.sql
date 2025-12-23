-- Final business-facing churn & repeat summaries

-- Repeat purchase summary by cohort
DROP TABLE IF EXISTS cohort_engine.repeat_summary;
CREATE TABLE cohort_engine.repeat_summary AS
SELECT
  cohort_month,
  COUNT(*) AS customers,
  SUM(is_repeat_buyer) AS repeat_buyers,
  ROUND(
    (SUM(is_repeat_buyer)::numeric / NULLIF(COUNT(*),0)) * 100,
    2
  ) AS repeat_rate_pct,
  ROUND(AVG(days_to_second_order)::numeric, 2) AS avg_days_to_second_order
FROM cohort_engine.repeat_purchase
GROUP BY 1
ORDER BY cohort_month;

CREATE INDEX ON cohort_engine.repeat_summary (cohort_month);

-- Churn summary by cohort
DROP TABLE IF EXISTS cohort_engine.churn_summary;
CREATE TABLE cohort_engine.churn_summary AS
SELECT
  cohort_month,
  churn_status,
  COUNT(*) AS customers
FROM cohort_engine.churn_flags
GROUP BY 1,2
ORDER BY cohort_month, churn_status;

CREATE INDEX ON cohort_engine.churn_summary (cohort_month, churn_status);
