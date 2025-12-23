SQL Cohort Analytics Engine

Overview
- Built a production-style analytics pipeline to analyze customer retention,
  repeat behavior, churn, RFM segments, and cohort-based LTV using PostgreSQL.

Data
- 4,000 customers, 8,600+ orders, realistic purchase & churn behavior
- Synthetic but behaviorally realistic e-commerce data

Tech Stack
- PostgreSQL (Dockerized)
- Advanced SQL (CTEs, window functions, cohort analysis)
- Python (data generation)

Key Outputs
- Cohort retention matrix + retention curves
- RFM customer segmentation with revenue attribution
- Cohort LTV and cumulative LTV curves
- Repeat purchase rates & churn flags by cohort

Business Questions Answered
- Which cohorts retain and monetize best over time?
- How quickly do cohorts reach meaningful LTV?
- Which customers are high-value but at churn risk?
- What share of customers ever become repeat buyers?

Why This Matters
- Mirrors real analyst workflows: raw data → clean views → final tables
- Outputs are BI-ready and decision-focused
