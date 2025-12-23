\copy (select * from cohort_engine.cohort_curves order by cohort_month, month_index) to 'exports/cohort_curves.csv' with (format csv, header true);
\copy (select * from cohort_engine.cohort_retention order by cohort_month, month_index) to 'exports/cohort_retention.csv' with (format csv, header true);
\copy (select * from cohort_engine.cohort_ltv_curves order by cohort_month, month_index) to 'exports/cohort_ltv_curves.csv' with (format csv, header true);
\copy (select * from cohort_engine.cohort_ltv order by cohort_month, month_index) to 'exports/cohort_ltv.csv' with (format csv, header true);
\copy (select * from cohort_engine.rfm_customer) to 'exports/rfm_customer.csv' with (format csv, header true);
\copy (select * from cohort_engine.rfm_summary order by segment_revenue desc) to 'exports/rfm_summary.csv' with (format csv, header true);
\copy (select * from cohort_engine.repeat_summary order by cohort_month) to 'exports/repeat_summary.csv' with (format csv, header true);
\copy (select * from cohort_engine.churn_summary order by cohort_month, churn_status) to 'exports/churn_summary.csv' with (format csv, header true);
