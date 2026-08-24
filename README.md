# 🍛 London Takeaway Food Orders — SQL Sales & Product Analysis

A 60-query SQL portfolio project analyzing 119K+ order-line records from a London takeaway business — covering revenue, product demand, pricing, peak trading periods, and Pareto concentration.

## 📊 Overview

This project analyses **119,183 order-line records** representing **19,658 unique orders** and **337 distinct products** from a London takeaway food-order dataset (two Indian takeaway restaurants), using **MySQL 8+**. The analysis combines an order-line transaction table with a product-price reference table, moving through data validation, order/basket behaviour, product demand and revenue, time-based patterns, and advanced commercial analysis (ranking, contribution, price bands, Pareto).

A key modelling point: the `orders` table is at **order-line level** — one order can span multiple rows, so row count ≠ order count. `COUNT(DISTINCT order_id)` is used throughout for accurate order counts.

## 🗂️ Domain & Business Context

| Element | Definition |
|---|---|
| Domain | Food Delivery / Takeaway |
| Geography | London, United Kingdom |
| Source | Kaggle |
| Primary fact table | `orders` |
| Reference table | `product_price` |
| Analytical view | `order_analysis` |
| Currency | £ / UK takeaway pricing |
| SQL engine | MySQL 8+ |

**Stakeholders:** Restaurant owner, Operations manager, Sales/commercial manager, Menu/product manager, Marketing manager, Data analyst.

## 🔍 Analytical Structure

The SQL project is organised into 3 tiers of increasing complexity:
- **20 basic validation questions** — row counts, distinct values, min/max/avg checks
- **20 bivariate analyses** — product × time, product × price, revenue × quantity
- **20 multivariate/advanced analyses** — ranking, contribution %, price bands, Pareto concentration

**SQL concepts covered:** `SELECT`, aggregation, `GROUP BY`, `HAVING`, `CASE`, `JOIN`s, subqueries, CTEs, and window functions (`RANK`, `DENSE_RANK`, `ROW_NUMBER`, `LAG`, `LEAD`).

## 🧮 Revenue Logic

Revenue isn't a supplied column — it's derived at order-line level:
```sql
quantity * product_price AS line_revenue
```
This is then aggregated to product, date, hour, or order level depending on the business question.

## ✅ Data Quality Assessment

| Check | Result |
|---|---|
| Order-line rows | 119,183 |
| Unique orders | 19,658 |
| Unique products | 337 |
| Null order_date | 72,574 |
| Negative quantity rows | 0 |
| Non-positive transaction prices | 0 |
| Products missing from price lookup | 765 (35 distinct items) |
| Distinct price mismatches (transaction vs reference) | 24 |

## 🔑 Core Dataset KPIs

| KPI | Value |
|---|---|
| Total quantity sold | 148,844 |
| Total revenue (derived) | £687,098.85 |
| Average order value | £34.95 |
| Average products per order | 6.07 |
| Product price range | £0.50 – £17.95 (avg £8.10) |
| Date range | 2016-01-06 to 2019-12-07 |

## 💡 Key Business Insights

- **Chicken Tikka Masala** is the top revenue product (~£35,531.50); **Plain Papadum** is the top volume product (18,056 units).
- **18:00 (6 PM)** is both the busiest hour by order count and the highest-revenue hour (~£80,430.70).
- The **top 10 products** contribute ~30.66% of total revenue — a Pareto-style concentration measure.
- The **£8+ price band** drives the most revenue (~£322,771.45), while **Medium orders (4–7 items)** generate the most revenue of the three basket-size segments.
- Quantity rank and revenue rank often diverge — high-volume products aren't always the highest revenue earners, and vice versa.
- Price validation surfaced 24 transaction/reference price mismatches, flagging `product_price` as unreliable for use as a standalone master price table without cleansing.

## 🛠️ Tools Used

- **MySQL 8+** — CTEs, window functions, aggregation, joins
- **Kaggle** — original dataset source

## 📁 Repository Contents

| File | Description |
|------|--------------|
| `*.sql` | Full SQL script — 60 queries across validation, bivariate, and advanced analysis |
| `London_Takeaway_Report.pdf` | Full project report with query outputs and business insights |
| `orders.csv` / `product_price.csv` | Source data tables (if included) |
| `README.md` | Project documentation (this file) |

## 🚀 How to Use

1. Clone or download this repository.
2. Set up a MySQL 8+ instance and load the `orders` and `product_price` tables.
3. Run the SQL script section by section (validation → bivariate → advanced).
4. Refer to the accompanying PDF report for query-by-query outputs and business interpretation.

## 📌 Recommended Portfolio Dashboard

| Section | Suggested KPIs / Visuals |
|---|---|
| Executive Overview | Total Revenue, Total Orders, Products Sold, Average Order Value |
| Product Performance | Top 10 by Revenue, Top 10 by Quantity, Revenue Contribution |
| Order Behaviour | Small/Medium/Large Orders, Avg Products per Order, High-Value Orders |
| Time Analysis | Orders by Hour, Revenue by Hour, Day-Hour Heatmap |
| Pricing | Revenue by Price Band, Price vs Revenue, Price Validation |
| Concentration | Pareto Curve / Cumulative Revenue Contribution |

## 📄 License

This project is open for educational and portfolio use. Data sourced from Kaggle; source/provenance statements are reproduced from the supplied project material rather than independently verified.
