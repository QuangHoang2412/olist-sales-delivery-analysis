# E-commerce Sales & Delivery Performance (Olist, Brazil)

**SQL (PostgreSQL) · Power BI · DAX** — an end-to-end analysis of ~96,000 delivered orders from a Brazilian online marketplace, from raw data to a three-page dashboard with business recommendations.

> **Key finding:** revenue more than doubled year on year but has been flat since January 2018, and late deliveries — only 6.8% of orders — are strongly associated with negative reviews: once an order is more than 3 days late, two thirds of customers leave a 1–2 star review.

![Executive Overview](images/01_executive_overview.png)

---

## 1. Business problem
Olist connects small sellers to customers across Brazil. Revenue grew strongly in 2017 but flattened in 2018. Management wants to know:

> **Where does revenue come from, and is poor delivery performance limiting customer satisfaction and future growth?**

| # | Analytical question |
|---|---|
| Q1 | How have revenue, orders and average order value changed over time? |
| Q2 | Which product categories and customer states drive revenue? |
| Q3 | How concentrated is revenue across order values? |
| Q4 | How often are orders late, by how much, and where and when is it worst? |
| Q5 | How is late delivery associated with review scores? |

## 2. Data
- **Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), licence CC BY-NC-SA 4.0. Real, anonymised orders from 2016–2018.
- **Size:** 9 related tables — 99,441 orders, 112,650 order items, 99,224 reviews, plus customers, sellers, products, payments and geolocation.
- **Analysis period:** January 2017 – August 2018 (2016 has only a handful of orders, and November 2016 has none).
- The raw CSV files are not stored in this repository; download them from Kaggle and run the scripts below.

## 3. Approach
```
Kaggle CSVs ─► PostgreSQL (raw schema) ─► data quality checks ─► SQL analysis (Q1–Q5)
            ─► clean views (business rules in one place) ─► Power BI model + DAX ─► dashboard
```
1. **Load & validate** — created 9 tables and checked every row count against the source files.
2. **Explore & analyse in SQL** — joins across up to 4 tables, CTEs, `CASE`, conditional counts and window functions (`LAG`, running totals, `ROW_NUMBER`, `% of total`).
3. **Reconcile** — every total was checked against an independent query (e.g. category revenue vs. total revenue, late orders by state vs. late orders overall).
4. **Build clean views** — `clean.fact_orders` (one row per order) and `clean.fact_order_items` (one row per product line) hold all KPI definitions, so every dashboard number follows the same rules.
5. **Model in Power BI** — star-style model with a date table (`DimDate`), measures in a dedicated `_Measures` table, report-level period filter.
6. **Dashboard** — three pages, each answering one question and ending with takeaways.

### KPI definitions
| KPI | Definition |
|---|---|
| Revenue | Sum of item prices (excluding freight) for delivered orders, BRL |
| Orders | Count of delivered orders |
| AOV | Revenue ÷ Orders |
| Late delivery | Delivered **after** the estimated delivery date (compared by date; delivery on the estimated date counts as on time) |
| Negative review | Average review score of 1–2 stars |

## 4. Dashboard
| Page | What it shows |
|---|---|
| **Executive Overview** | KPI cards, monthly revenue trend, orders vs. late rate by month |
| **Sales Mix** | Top 10 categories, revenue by state, revenue concentration by order value; state filter |
| **Delivery & Satisfaction** | Late rate by state (states above the national average highlighted), review scores by delay length, recommendations |

![Sales Mix](images/02_sales_mix.png)
![Delivery & Satisfaction](images/03_delivery_satisfaction.png)

## 5. Key insights
1. **Growth is slowing.** Revenue for Jan–Aug 2018 was 141% higher than for Jan–Aug 2017, but monthly revenue has stayed between BRL 0.83M and 0.98M since January 2018. The 2017 peak was November (+52% month on month), the Black Friday month.
2. **Revenue is concentrated in high-value orders.** Orders above BRL 200 are 15% of orders but 49.6% of revenue; orders below BRL 50 are 30% of orders but 6.9% of revenue.
3. **Demand is concentrated in the Southeast.** São Paulo accounts for about 42% of delivered orders; São Paulo, Rio de Janeiro and Minas Gerais together for about two thirds. health_beauty is a top-3 category in 23 of 27 states.
4. **Delays are concentrated in place and time.** North-eastern states (e.g. MA 17.4%, CE 13.8%) and Rio de Janeiro (12.1%) have late rates 2–3 times São Paulo's (4.5%). Three months — Nov 2017, Feb 2018 and Mar 2018 — account for 22% of orders but 48% of late deliveries.
5. **Long delays drive negative reviews.** Late orders average 2.27/5 vs. 4.29/5 for on-time orders. The share of 1–2 star reviews is 9% for on-time orders, 32% at 1–3 days late, 68% at 4–7 days and about 80% beyond a week.

## 6. Recommendations
1. **Fix the worst routes first.** Review carrier performance to Rio de Janeiro and the North-East. Bringing RJ to São Paulo's late rate would mean about 940 fewer late orders.
2. **Act before the 3-day threshold.** Flag orders likely to arrive more than 3 days late and contact customers proactively.
3. **Plan capacity for peaks.** Prepare delivery capacity ahead of Black Friday, and investigate why delays spiked in Feb–Mar 2018 without a rise in order volume.
4. **Protect high-value orders.** Monitor delivery performance for orders above BRL 200 separately, as they carry half of revenue.

## 7. Data quality & limitations
- 1.3% of revenue (BRL 176k) comes from products with no category or no English translation; these are kept and labelled rather than dropped, so category totals reconcile with total revenue.
- Review analysis covers delivered orders that have a review (95,824 orders); orders without reviews are excluded.
- The estimated delivery dates are very conservative (some orders arrived up to 147 days early).
- Only delivered orders are analysed; for the last months, orders still in transit are not yet included, which may understate recent late rates.
- The link between late delivery and low reviews is an **association**, not proof of cause.
- Data covers one Brazilian marketplace in 2016–2018 and has no cost data, so profitability is out of scope.

## 8. Repository structure
```
├── README.md
├── sql/
│   ├── 01_create_tables.sql        # raw schema, 9 tables
│   ├── 02_load_data.sql            # \copy from CSV (run in psql)
│   ├── 03_check_load.sql           # row-count validation
│   ├── 04_analysis_q1_q5.sql       # analysis queries
│   ├── 05_create_clean_views.sql   # business-ready views for Power BI
│   └── 06_check_clean_views.sql    # reconciliation checks
├── powerbi/
│   └── olist_sales_delivery.pbip   # Power BI project (report + semantic model as text files)
└── images/                         # dashboard screenshots
```

## 9. How to reproduce
1. Install PostgreSQL and create a database `olist`.
2. Download the dataset from Kaggle.
3. Run `sql/01` in a SQL client, then `sql/02` in `psql` (update the file path), then `sql/03` to validate.
4. Run `sql/05` to create the clean views and `sql/06` to check them.
5. Open `powerbi/olist_sales_delivery.pbip` in Power BI Desktop and refresh with your PostgreSQL credentials.

---
**Author:** Hoang Cong Minh Quang · MSc Information Management, KU Leuven · [LinkedIn](https://www.linkedin.com/in/quang-hoang-cong-minh) · [Portfolio](https://quanghoang2412.notion.site/42d16e247c9d818ca8bfeee273e96a4e)
