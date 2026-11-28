# Retail Sales Analysis (Google BigQuery)

**Author:** Wendell Williams Jr.
**Tools:** Google BigQuery (Standard SQL), Python (pandas, matplotlib)
**Repo:** https://github.com/wmwilliamsjr/retail-sales-bigquery

## The Question
For a multi-region retailer, where do revenue and profit come from — across categories,
products, stores, and customers — and which trends, customer segments, and operational
issues should management act on?

## Why It Matters
Retail and e-commerce teams run exactly this analysis to steer merchandising, marketing,
and inventory. The techniques — trend analysis, cohort logic, RFM segmentation, and ranking
within groups — transfer directly to any analytics role, and the work runs on BigQuery, a
cloud data warehouse used in real production environments.

## What I Found
1. The business generated **$866K in net revenue** across **5,563 completed orders**, moving
   **19,136 units** at an **average order value of $155.68**.
2. **Electronics led on both fronts** — highest revenue (~$239K) *and* highest gross margin at
   **61%** — making it the clear anchor category.
3. Revenue was **episodic rather than steadily growing**, bouncing month to month; the sharpest
   single-month gain was **+16.6% in March**.
4. The **top 20 customers by RFM score all classified as "Champions"** — the most recent,
   frequent, and highest-spending segment — making them the clearest **retention priority**.
5. **Sports & Outdoors had the highest return rate at 5%**, worth a closer look at sizing or
   product fit.

## Methodology
- **Data warehouse:** loaded a 5-table retail model (stores, customers, products, orders,
  order_items) into a Google BigQuery dataset.
- **Data:** generated a seeded, reproducible dataset (~6,000 orders) — see `python/generate_data.py`.
- **Analysis:** 13 commented BigQuery Standard SQL queries spanning aggregation/joins,
  time-series with `LAG` and running totals, RFM segmentation with `NTILE`, store ranking with
  `RANK` (River North led the Midwest region), and operational metrics — see
  `sql/03_business_analysis.sql`.
- **Visualization:** Python + matplotlib — see `python/visualize.py` and `charts/`.

## Key Charts
![Monthly Revenue Trend](charts/01_monthly_trend.png)
![Revenue by Category](charts/02_revenue_by_category.png)
![Top Customers](charts/03_top_customers.png)

![BigQuery console](screenshots/bigquery_console.png)

## Repository Structure
```
retail-sales-bigquery/
├── README.md
├── sql/          # 03_business_analysis.sql: 13 analytical queries (A1–E2)
├── python/       # data generator + chart script
├── requirements.txt
├── LICENSE
├── charts/       # PNG outputs
└── screenshots/  # BigQuery console screenshot
```

## Run it

1. Install packages: `pip install -r requirements.txt`
2. Generate the data (seeded, so it's identical every run): `cd python` then `python generate_data.py`. This writes 5 CSVs to `data/`.
3. In the Google Cloud console, create a BigQuery dataset named `retail_sales` and load each CSV as a table with the same name (`stores`, `customers`, `products`, `orders`, `order_items`), using schema auto-detect.
4. Open `sql/03_business_analysis.sql` in the BigQuery editor and run the queries.
5. Save three results as CSVs in `query_results/`: B1 → `monthly_trend.csv`, A2 → `revenue_by_category.csv`, C1 → `top_customers.csv`.
6. Create the charts: `python visualize.py`

## Limitations & Next Steps
- Data is synthetic (seeded for reproducibility); patterns are realistic but not real-world.
- A natural follow-up is a Power BI or Looker Studio dashboard on the same data.

## About Me
Certified Pharmacy Technician (CPhT) with 10+ years in pharmacy: oncology compounding, drug ordering and inventory at Florida Cancer Specialists, and earlier roles in 340B-covered hospitals and a Federally Qualified Health Center, including drug shortage forecasting at Tallahassee Memorial HealthCare. Pursuing a B.S. in Data Analytics at SNHU; Google Advanced Data Analytics certified. Open to data analyst roles in healthcare, managed care and pharmacy benefits.