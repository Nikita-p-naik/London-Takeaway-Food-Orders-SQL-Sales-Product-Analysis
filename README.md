# London Takeaway Orders: SQL Sales & Product Analysis

A MySQL project analysing order-line data from London Indian takeaway restaurants: 60 queries covering order behaviour, product demand, pricing, revenue concentration and data quality. It uses CTEs, window functions (RANK, DENSE_RANK, ROW_NUMBER, LAG), subqueries, CASE segmentation and Pareto analysis.

## Business questions

1. Which products drive revenue, and which only drive volume?
2. How do order size and price points affect revenue?
3. How concentrated is revenue across the menu?
4. Can the price list and product names be trusted as reference data?

## Key findings

- **Large orders earn the most per order:** orders with 8+ products are 26% of orders but 38% of revenue (£264.7K of £687.1K). Their average value is £52.44, against £18.41 for small orders (1-3 products).
- **Expensive dishes drive revenue:** items priced £8+ bring 47% of revenue from 23% of units. Items under £1 are 21% of units but only 3% of revenue.
- **Volume and value are different products:** Plain Papadum sells the most units (18,056, 12.1% of units), while Chicken Tikka Masala earns the most revenue (£35.5K, 5.2%). Pilau Rice and Naan are strong on both.
- **Revenue is spread across the menu:** no product exceeds 5.2% of revenue, and the top 10 products together bring 30.7%.
- **Bundle candidates:** Plain Papadum (avg 2.81 units per line), Pilau Rice and Naan are most often bought in multiples.
- **Reference data is incomplete:** 24 products sell at a different price from the price list, and 35 sold products are missing from it, so the price list is used as a check, not a master table.

## Dataset

- Real takeaway order records from two Indian takeaway restaurants in London (Kaggle). This description comes from the project material and has not been independently verified.
- `orders` (order lines): `order_id`, `order_date`, `item_name`, `quantity`, `product_price`, `total_products`
- `product_price` (price list): `item_name`, `product_price`
- Analysed: 119,183 order lines, 19,658 orders, prices from £0.50 to £17.95
- Revenue is derived as `quantity * product_price` (line_revenue).

**Data notes**

- The orders table is at order-line level, so orders are counted with `COUNT(DISTINCT order_id)`, never `COUNT(*)`.
- Dates must be loaded with `STR_TO_DATE`. MySQL's default parsing swaps day and month and turns about 61% of dates into NULL; the SQL file includes load checks for this.
- Product names have spelling variants (for example "Saag - king-prawn" vs "Saag - King Prawn", "Kurma" vs "Korma"). A name map merges them before analysis.
- The source description mentions about 33K orders; this analysis covers the 19,658 loaded.

## SQL structure

| Section | Queries | Focus |
|---|---|---|
| Basic validation | Q01-Q20 | Row and order counts, price and quantity ranges, date range, basket size |
| Bivariate analysis | Q21-Q40 | Product, price, day and hour breakdowns |
| Advanced analysis | Q41-Q60 | Rankings, running totals, LAG growth, price bands, order segmentation, Pareto |

Also included: load checks, a product-name cleaning step, and the `order_analysis` view that adds line revenue and date parts.

## Repository contents

| File | Description |
|---|---|
| `london_takeaway_analysis.sql` | Table setup, load checks, name cleaning and all 60 queries |
| `london_takeaway_project_report.docx` | Query-by-query outputs and written insights |
| `README.md` | Project overview |

## How to run

1. Download the dataset and create the two tables using the SQL file.
2. Load `orders.csv` with the `LOAD DATA` statement in the file. Set the `STR_TO_DATE` format to match the CSV, then run the load checks (NULL dates must be 0).
3. Run the name-cleaning step and the views, then run the queries one by one.

## Author

**Nikita Naik** · [LinkedIn](https://www.linkedin.com/in/nikita-naik-bab62a1b9/) · [GitHub](https://github.com/Nikita-p-naik)
