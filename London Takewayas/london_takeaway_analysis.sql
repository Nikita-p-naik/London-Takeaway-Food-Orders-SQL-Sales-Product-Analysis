-- ================================================================
-- LONDON TAKEAWAY FOOD ORDERS - SQL SALES & PRODUCT ANALYSIS
-- 60 SQL QUERIES (Q01-Q60) + data-quality checks
-- MySQL 8+
-- Tables : orders (order lines), product_price (price list)
-- Views  : orders_clean, product_price_clean, order_analysis
-- Revenue: line_revenue = quantity * product_price
-- Note   : orders is at ORDER-LINE level, so use COUNT(DISTINCT order_id)
--          for order counts, never COUNT(*).
-- ================================================================

CREATE DATABASE IF NOT EXISTS takeaway_analysis;
USE takeaway_analysis;

-- Create tables
CREATE TABLE IF NOT EXISTS orders (
    order_id INT,
    order_date DATETIME,
    item_name VARCHAR(255),
    quantity INT,
    product_price DECIMAL(10,2),
    total_products INT
);

CREATE TABLE IF NOT EXISTS product_price (
    item_name VARCHAR(255),
    product_price DECIMAL(10,2)
);

-- ----------------------------------------------------------------
-- STEP 1: LOAD THE DATA
-- IMPORTANT: order_date must be converted with STR_TO_DATE.
-- Letting MySQL guess the format can swap day and month (dd/mm vs mm/dd)
-- and turn every date with a day > 12 into NULL.
-- Change '%d/%m/%Y %H:%i' so it matches how the date is written in the CSV
-- (e.g. 06/01/2016 14:46 -> '%d/%m/%Y %H:%i').
-- ----------------------------------------------------------------
-- LOAD DATA LOCAL INFILE 'C:/SQL_Project/orders.csv'
-- INTO TABLE orders
-- FIELDS TERMINATED BY ',' ENCLOSED BY '"'
-- IGNORE 1 ROWS
-- (order_id, @order_date, item_name, quantity, product_price, total_products)
-- SET order_date = STR_TO_DATE(@order_date, '%d/%m/%Y %H:%i');

-- LOAD DATA LOCAL INFILE 'C:/SQL_Project/product_price.csv'
-- INTO TABLE product_price
-- FIELDS TERMINATED BY ',' ENCLOSED BY '"'
-- IGNORE 1 ROWS
-- (item_name, product_price);

-- ----------------------------------------------------------------
-- STEP 2: LOAD CHECKS (run after loading; fix the import if any fail)
-- ----------------------------------------------------------------
-- 2a. Rows loaded (compare with the number of rows in the CSV)
SELECT COUNT(*) AS rows_loaded, COUNT(DISTINCT order_id) AS orders_loaded FROM orders;

-- 2b. Must return 0 - any NULL date means the date format did not match
SELECT COUNT(*) AS null_order_dates FROM orders WHERE order_date IS NULL;

-- 2c. Days 13-31 must appear; if only days 1-12 appear, day and month are swapped
SELECT DAY(order_date) AS day_of_month, COUNT(*) AS order_lines
FROM orders GROUP BY DAY(order_date) ORDER BY day_of_month;

-- ----------------------------------------------------------------
-- STEP 3: CLEAN PRODUCT NAMES
-- The same product is spelled in several ways (e.g. "Saag - king-prawn"
-- vs "Saag - King Prawn", "Kurma" vs "Korma"). A name key (lower case,
-- punctuation removed, Kurma -> Korma) groups the variants and the most
-- frequent spelling becomes the clean name.
-- ----------------------------------------------------------------
DROP TABLE IF EXISTS product_name_map;
CREATE TABLE product_name_map AS
WITH all_names AS (
    SELECT item_name, COUNT(*) AS name_count
    FROM (SELECT item_name FROM orders UNION ALL SELECT item_name FROM product_price) AS n
    GROUP BY item_name),
keyed AS (
    SELECT item_name, name_count,
           REPLACE(LOWER(TRIM(REGEXP_REPLACE(item_name, '[^A-Za-z0-9]+', ' '))), 'kurma', 'korma') AS name_key
    FROM all_names),
ranked AS (
    SELECT item_name, name_key,
           ROW_NUMBER() OVER (PARTITION BY name_key ORDER BY name_count DESC, item_name) AS rn
    FROM keyed)
SELECT r.item_name AS raw_name, c.item_name AS clean_name
FROM ranked r JOIN ranked c ON c.name_key = r.name_key AND c.rn = 1;

-- 3a. Review what was merged (check every group makes sense)
SELECT clean_name, COUNT(*) AS spellings, GROUP_CONCAT(raw_name ORDER BY raw_name SEPARATOR ' | ') AS merged_names
FROM product_name_map GROUP BY clean_name HAVING COUNT(*) > 1 ORDER BY clean_name;

CREATE OR REPLACE VIEW orders_clean AS
SELECT o.order_id, o.order_date, COALESCE(m.clean_name, o.item_name) AS item_name,
       o.quantity, o.product_price, o.total_products
FROM orders o LEFT JOIN product_name_map m ON m.raw_name = o.item_name;

CREATE OR REPLACE VIEW product_price_clean AS
SELECT COALESCE(m.clean_name, p.item_name) AS item_name, MAX(p.product_price) AS product_price
FROM product_price p LEFT JOIN product_name_map m ON m.raw_name = p.item_name
GROUP BY COALESCE(m.clean_name, p.item_name);

-- Revenue view
CREATE OR REPLACE VIEW order_analysis AS
SELECT order_id, order_date, item_name, quantity, product_price, total_products,
       quantity * product_price AS line_revenue,
       DATE(order_date) AS order_day,
       YEAR(order_date) AS order_year,
       MONTH(order_date) AS order_month,
       DAY(order_date) AS order_day_number,
       HOUR(order_date) AS order_hour
FROM orders_clean;


-- ================================================================
-- Q01: How many total order-line records are present?
-- ================================================================
SELECT COUNT(*) AS total_order_lines FROM orders;

-- ================================================================
-- Q02: How many unique orders are present?
-- ================================================================
SELECT COUNT(DISTINCT order_id) AS unique_orders FROM orders;

-- ================================================================
-- Q03: How many unique products are available (after name cleaning)?
-- ================================================================
SELECT COUNT(DISTINCT item_name) AS unique_products FROM orders_clean;

-- ================================================================
-- Q04: What is the minimum product price?
-- ================================================================
SELECT MIN(product_price) AS minimum_product_price FROM product_price;

-- ================================================================
-- Q05: What is the maximum product price?
-- ================================================================
SELECT MAX(product_price) AS maximum_product_price FROM product_price;

-- ================================================================
-- Q06: What is the average product price?
-- ================================================================
SELECT ROUND(AVG(product_price), 2) AS average_product_price FROM product_price;

-- ================================================================
-- Q07: What is the total quantity of products sold?
-- ================================================================
SELECT SUM(quantity) AS total_quantity_sold FROM orders;

-- ================================================================
-- Q08: What is the average quantity per order line?
-- ================================================================
SELECT ROUND(AVG(quantity), 2) AS average_quantity_per_line FROM orders;

-- ================================================================
-- Q09: What is the minimum quantity ordered for a product line?
-- ================================================================
SELECT MIN(quantity) AS minimum_quantity FROM orders;

-- ================================================================
-- Q10: What is the maximum quantity ordered for a product line?
-- ================================================================
SELECT MAX(quantity) AS maximum_quantity FROM orders;

-- ================================================================
-- Q11: How many unique order dates are available?
-- ================================================================
SELECT COUNT(DISTINCT DATE(order_date)) AS unique_order_dates FROM orders;

-- ================================================================
-- Q12: What is the earliest order date?
-- ================================================================
SELECT MIN(order_date) AS earliest_order_date FROM orders;

-- ================================================================
-- Q13: What is the latest order date?
-- ================================================================
SELECT MAX(order_date) AS latest_order_date FROM orders;

-- ================================================================
-- Q14: How many orders were placed after 8 PM?
-- ================================================================
SELECT COUNT(DISTINCT order_id) AS orders_after_8pm FROM orders WHERE HOUR(order_date) >= 20;

-- ================================================================
-- Q15: How many different product price levels exist?
-- ================================================================
SELECT COUNT(DISTINCT product_price) AS distinct_price_levels FROM product_price;

-- ================================================================
-- Q16: Which products occur most frequently in order lines?
-- ================================================================
SELECT item_name, COUNT(*) AS order_line_count FROM orders_clean GROUP BY item_name ORDER BY order_line_count DESC;

-- ================================================================
-- Q17: What is the average number of products per order?
-- ================================================================
SELECT ROUND(AVG(total_products), 2) AS average_products_per_order
FROM (SELECT order_id, MAX(total_products) AS total_products FROM orders GROUP BY order_id) AS order_summary;

-- ================================================================
-- Q18: What is the smallest order by number of products?
-- ================================================================
SELECT order_id, MAX(total_products) AS total_products FROM orders GROUP BY order_id ORDER BY total_products ASC LIMIT 1;

-- ================================================================
-- Q19: What is the largest order by number of products?
-- ================================================================
SELECT order_id, MAX(total_products) AS total_products FROM orders GROUP BY order_id ORDER BY total_products DESC LIMIT 1;

-- ================================================================
-- Q20: What percentage of order lines have quantity greater than 1?
-- ================================================================
SELECT ROUND(100.0 * SUM(CASE WHEN quantity > 1 THEN 1 ELSE 0 END) / COUNT(*), 2) AS percentage_quantity_above_one FROM orders;

-- ================================================================
-- Q21: Total quantity sold by product
-- ================================================================
SELECT item_name, SUM(quantity) AS total_quantity FROM order_analysis GROUP BY item_name ORDER BY total_quantity DESC;

-- ================================================================
-- Q22: Revenue generated by each product
-- ================================================================
SELECT item_name, ROUND(SUM(line_revenue), 2) AS total_revenue FROM order_analysis GROUP BY item_name ORDER BY total_revenue DESC;

-- ================================================================
-- Q23: Average selling price by product
-- ================================================================
SELECT item_name, ROUND(AVG(product_price), 2) AS average_price FROM order_analysis GROUP BY item_name ORDER BY average_price DESC;

-- ================================================================
-- Q24: Which products earn more than the average product revenue?
-- ================================================================
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS total_revenue FROM order_analysis GROUP BY item_name)
SELECT item_name, ROUND(total_revenue, 2) AS total_revenue
FROM product_revenue
WHERE total_revenue > (SELECT AVG(total_revenue) FROM product_revenue)
ORDER BY total_revenue DESC;

-- ================================================================
-- Q25: Product price and total quantity relationship
-- ================================================================
SELECT product_price, SUM(quantity) AS total_quantity FROM order_analysis GROUP BY product_price ORDER BY product_price;

-- ================================================================
-- Q26: Average order value by day
-- ================================================================
WITH order_values AS (
SELECT order_id, order_day, SUM(line_revenue) AS order_value
FROM order_analysis GROUP BY order_id, order_day)
SELECT order_day, ROUND(AVG(order_value), 2) AS average_order_value
FROM order_values GROUP BY order_day ORDER BY order_day;

-- ================================================================
-- Q27: Number of orders by date
-- ================================================================
SELECT order_day, COUNT(DISTINCT order_id) AS order_count FROM order_analysis GROUP BY order_day ORDER BY order_day;

-- ================================================================
-- Q28: Revenue by date
-- ================================================================
SELECT order_day, ROUND(SUM(line_revenue), 2) AS revenue FROM order_analysis GROUP BY order_day ORDER BY order_day;

-- ================================================================
-- Q29: Products appearing in large orders
-- ================================================================
SELECT item_name, AVG(total_products) AS average_order_size FROM order_analysis GROUP BY item_name ORDER BY average_order_size DESC;

-- ================================================================
-- Q30: Average quantity per product
-- ================================================================
SELECT item_name, ROUND(AVG(quantity), 2) AS average_quantity FROM order_analysis GROUP BY item_name ORDER BY average_quantity DESC;

-- ================================================================
-- Q31: Each product's share of total units sold (%)
-- ================================================================
SELECT item_name, SUM(quantity) AS total_quantity,
ROUND(100 * SUM(quantity) / SUM(SUM(quantity)) OVER (), 2) AS quantity_share_percent
FROM order_analysis GROUP BY item_name ORDER BY total_quantity DESC;

-- ================================================================
-- Q32: Average order size by date
-- ================================================================
SELECT order_day, ROUND(AVG(total_products), 2) AS average_order_size
FROM (SELECT DISTINCT order_id, order_day, total_products FROM order_analysis) AS x
GROUP BY order_day ORDER BY order_day;

-- ================================================================
-- Q33: Revenue by product price
-- ================================================================
SELECT product_price, ROUND(SUM(line_revenue), 2) AS total_revenue FROM order_analysis GROUP BY product_price ORDER BY product_price;

-- ================================================================
-- Q34: Product price and revenue
-- ================================================================
SELECT item_name, MAX(product_price) AS product_price, ROUND(SUM(line_revenue), 2) AS total_revenue
FROM order_analysis GROUP BY item_name ORDER BY total_revenue DESC;

-- ================================================================
-- Q35: Quantity by hour
-- ================================================================
SELECT order_hour, SUM(quantity) AS total_quantity FROM order_analysis GROUP BY order_hour ORDER BY order_hour;

-- ================================================================
-- Q36: Orders by hour
-- ================================================================
SELECT order_hour, COUNT(DISTINCT order_id) AS order_count FROM order_analysis GROUP BY order_hour ORDER BY order_hour;

-- ================================================================
-- Q37: Revenue by hour
-- ================================================================
SELECT order_hour, ROUND(SUM(line_revenue), 2) AS revenue FROM order_analysis GROUP BY order_hour ORDER BY revenue DESC;

-- ================================================================
-- Q38: Products commonly ordered in quantity greater than one
-- ================================================================
SELECT item_name, COUNT(*) AS lines_with_multiple_quantity FROM order_analysis
WHERE quantity > 1 GROUP BY item_name ORDER BY lines_with_multiple_quantity DESC;

-- ================================================================
-- Q39: Which price points sell the most units (share of units, ranked)?
-- ================================================================
SELECT product_price, SUM(quantity) AS total_quantity,
ROUND(100 * SUM(quantity) / SUM(SUM(quantity)) OVER (), 2) AS quantity_share_percent,
RANK() OVER (ORDER BY SUM(quantity) DESC) AS quantity_rank
FROM order_analysis GROUP BY product_price ORDER BY quantity_rank;

-- ================================================================
-- Q40: Average order value by day of week
-- ================================================================
WITH order_values AS (
SELECT order_id, DATE(order_date) AS order_day, SUM(line_revenue) AS order_value
FROM order_analysis GROUP BY order_id, DATE(order_date))
SELECT DAYNAME(order_day) AS day_of_week, ROUND(AVG(order_value), 2) AS average_order_value
FROM order_values GROUP BY DAYNAME(order_day) ORDER BY average_order_value DESC;

-- ================================================================
-- Q41: Top 10 products by revenue and revenue contribution
-- ================================================================
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY item_name),
total_revenue AS (SELECT SUM(revenue) AS total_revenue FROM product_revenue)
SELECT pr.item_name, ROUND(pr.revenue,2) AS revenue,
ROUND(100*pr.revenue/tr.total_revenue,2) AS revenue_percentage
FROM product_revenue pr CROSS JOIN total_revenue tr ORDER BY revenue DESC LIMIT 10;

-- ================================================================
-- Q42: Rank all products by revenue
-- ================================================================
SELECT item_name, ROUND(SUM(line_revenue),2) AS revenue,
RANK() OVER (ORDER BY SUM(line_revenue) DESC) AS revenue_rank
FROM order_analysis GROUP BY item_name;

-- ================================================================
-- Q43: Rank products by revenue for each day
-- ================================================================
WITH daily_product_revenue AS (
SELECT order_day, item_name, SUM(line_revenue) AS revenue
FROM order_analysis GROUP BY order_day, item_name)
SELECT order_day, item_name, ROUND(revenue,2) AS revenue,
RANK() OVER (PARTITION BY order_day ORDER BY revenue DESC) AS daily_rank
FROM daily_product_revenue;

-- ================================================================
-- Q44: Peak hour and day combination by order volume
-- ================================================================
SELECT DAYNAME(order_day) AS day_of_week, order_hour, COUNT(DISTINCT order_id) AS order_count
FROM order_analysis GROUP BY DAYNAME(order_day), order_hour ORDER BY order_count DESC LIMIT 10;

-- ================================================================
-- Q45: Peak hour and day combination by revenue
-- ================================================================
SELECT DAYNAME(order_day) AS day_of_week, order_hour, ROUND(SUM(line_revenue),2) AS revenue
FROM order_analysis GROUP BY DAYNAME(order_day), order_hour ORDER BY revenue DESC LIMIT 10;

-- ================================================================
-- Q46: Revenue contribution of every product
-- ================================================================
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY item_name)
SELECT item_name, ROUND(revenue,2) AS revenue,
ROUND(100*revenue/SUM(revenue) OVER (),2) AS revenue_percentage
FROM product_revenue ORDER BY revenue DESC;

-- ================================================================
-- Q47: Running total of daily revenue
-- ================================================================
WITH daily_revenue AS (
SELECT order_day, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY order_day)
SELECT order_day, ROUND(revenue,2) AS daily_revenue,
ROUND(SUM(revenue) OVER (ORDER BY order_day ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW),2) AS cumulative_revenue
FROM daily_revenue ORDER BY order_day;

-- ================================================================
-- Q48: Day-over-day revenue growth
-- ================================================================
WITH daily_revenue AS (
SELECT order_day, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY order_day),
previous_day AS (
SELECT order_day, revenue, LAG(revenue) OVER (ORDER BY order_day) AS previous_revenue
FROM daily_revenue)
SELECT order_day, ROUND(revenue,2) AS revenue, ROUND(previous_revenue,2) AS previous_day_revenue,
ROUND(100*(revenue-previous_revenue)/NULLIF(previous_revenue,0),2) AS revenue_growth_percentage
FROM previous_day ORDER BY order_day;

-- ================================================================
-- Q49: Bottom 10 products by revenue (candidates for menu review)
-- ================================================================
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY item_name)
SELECT item_name, ROUND(revenue,2) AS revenue,
DENSE_RANK() OVER (ORDER BY revenue ASC) AS lowest_revenue_rank
FROM product_revenue ORDER BY revenue ASC LIMIT 10;

-- ================================================================
-- Q50: Highest revenue product for every day
-- ================================================================
WITH daily_product AS (
SELECT order_day, item_name, SUM(line_revenue) AS revenue
FROM order_analysis GROUP BY order_day, item_name),
ranked_products AS (
SELECT order_day, item_name, revenue,
ROW_NUMBER() OVER (PARTITION BY order_day ORDER BY revenue DESC) AS rn
FROM daily_product)
SELECT order_day, item_name, ROUND(revenue,2) AS revenue
FROM ranked_products WHERE rn=1 ORDER BY order_day;

-- ================================================================
-- Q51: Orders larger than average order size
-- ================================================================
WITH order_summary AS (
SELECT order_id, MAX(total_products) AS total_products FROM orders GROUP BY order_id),
average_order AS (SELECT AVG(total_products) AS avg_products FROM order_summary)
SELECT o.order_id, o.total_products FROM order_summary o CROSS JOIN average_order a
WHERE o.total_products > a.avg_products ORDER BY o.total_products DESC;

-- ================================================================
-- Q52: High-value orders above average order value
-- ================================================================
WITH order_values AS (
SELECT order_id, SUM(line_revenue) AS order_value FROM order_analysis GROUP BY order_id),
average_value AS (SELECT AVG(order_value) AS average_order_value FROM order_values)
SELECT o.order_id, ROUND(o.order_value,2) AS order_value
FROM order_values o CROSS JOIN average_value a
WHERE o.order_value > a.average_order_value ORDER BY order_value DESC;

-- ================================================================
-- Q53: Product price validation
-- ================================================================
SELECT DISTINCT o.item_name, o.product_price AS transaction_price, p.product_price AS reference_price
FROM orders_clean o INNER JOIN product_price_clean p ON o.item_name=p.item_name
WHERE o.product_price<>p.product_price;

-- ================================================================
-- Q54: Products missing from price lookup
-- ================================================================
SELECT DISTINCT o.item_name FROM orders_clean o LEFT JOIN product_price_clean p ON o.item_name=p.item_name
WHERE p.item_name IS NULL;

-- ================================================================
-- Q55: Revenue by price band
-- ================================================================
SELECT CASE WHEN product_price<1 THEN 'Under £1' WHEN product_price<3 THEN '£1 - £2.99'
WHEN product_price<5 THEN '£3 - £4.99' WHEN product_price<8 THEN '£5 - £7.99' ELSE '£8+' END AS price_band,
COUNT(DISTINCT order_id) AS orders, SUM(quantity) AS quantity_sold,
ROUND(SUM(line_revenue),2) AS revenue, ROUND(AVG(product_price),2) AS average_price
FROM order_analysis
GROUP BY CASE WHEN product_price<1 THEN 'Under £1' WHEN product_price<3 THEN '£1 - £2.99'
WHEN product_price<5 THEN '£3 - £4.99' WHEN product_price<8 THEN '£5 - £7.99' ELSE '£8+' END
ORDER BY revenue DESC;

-- ================================================================
-- Q56: Rank products within each price band
-- ================================================================
WITH product_summary AS (
SELECT item_name, MAX(product_price) AS price, SUM(line_revenue) AS revenue,
CASE WHEN MAX(product_price)<1 THEN 'Under £1' WHEN MAX(product_price)<3 THEN '£1 - £2.99'
WHEN MAX(product_price)<5 THEN '£3 - £4.99' WHEN MAX(product_price)<8 THEN '£5 - £7.99' ELSE '£8+' END AS price_band
FROM order_analysis GROUP BY item_name)
SELECT item_name, price_band, ROUND(price,2) AS price, ROUND(revenue,2) AS revenue,
RANK() OVER (PARTITION BY price_band ORDER BY revenue DESC) AS price_band_rank
FROM product_summary ORDER BY price_band, price_band_rank;

-- ================================================================
-- Q57: Products with above-average quantity
-- ================================================================
WITH product_quantity AS (
SELECT item_name, SUM(quantity) AS total_quantity FROM order_analysis GROUP BY item_name),
average_quantity AS (SELECT AVG(total_quantity) AS avg_quantity FROM product_quantity)
SELECT p.item_name, p.total_quantity FROM product_quantity p CROSS JOIN average_quantity a
WHERE p.total_quantity>a.avg_quantity ORDER BY p.total_quantity DESC;

-- ================================================================
-- Q58: Order size segmentation
-- ================================================================
WITH order_summary AS (
SELECT order_id, MAX(total_products) AS total_products, SUM(line_revenue) AS order_value
FROM order_analysis GROUP BY order_id)
SELECT CASE WHEN total_products<=3 THEN 'Small Order' WHEN total_products<=7 THEN 'Medium Order' ELSE 'Large Order' END AS order_segment,
COUNT(*) AS order_count, ROUND(SUM(order_value),2) AS revenue,
ROUND(AVG(order_value),2) AS average_order_value, ROUND(AVG(total_products),2) AS average_products
FROM order_summary
GROUP BY CASE WHEN total_products<=3 THEN 'Small Order' WHEN total_products<=7 THEN 'Medium Order' ELSE 'Large Order' END
ORDER BY revenue DESC;

-- ================================================================
-- Q59: Product revenue versus quantity
-- ================================================================
WITH product_summary AS (
SELECT item_name, SUM(quantity) AS total_quantity, SUM(line_revenue) AS total_revenue, AVG(product_price) AS average_price
FROM order_analysis GROUP BY item_name)
SELECT item_name, total_quantity, ROUND(total_revenue,2) AS total_revenue, ROUND(average_price,2) AS average_price,
RANK() OVER (ORDER BY total_quantity DESC) AS quantity_rank,
RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM product_summary ORDER BY total_revenue DESC;

-- ================================================================
-- Q60: Pareto analysis - products contributing to 80% of revenue
-- ================================================================
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY item_name),
ranked_products AS (
SELECT item_name, revenue,
SUM(revenue) OVER (ORDER BY revenue DESC, item_name ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue,
SUM(revenue) OVER () AS total_revenue
FROM product_revenue)
SELECT item_name, ROUND(revenue,2) AS revenue,
ROUND(100*cumulative_revenue/total_revenue,2) AS cumulative_revenue_percentage
FROM ranked_products ORDER BY revenue DESC, item_name;

-- Q60 (part 2): how many products make up 80% of revenue?
WITH product_revenue AS (
SELECT item_name, SUM(line_revenue) AS revenue FROM order_analysis GROUP BY item_name),
cumulative AS (
SELECT item_name, revenue,
SUM(revenue) OVER (ORDER BY revenue DESC, item_name ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_revenue,
SUM(revenue) OVER () AS total_revenue
FROM product_revenue)
SELECT COUNT(*) AS products_for_80_percent_revenue,
(SELECT COUNT(*) FROM product_revenue) AS total_products,
ROUND(100 * COUNT(*) / (SELECT COUNT(*) FROM product_revenue), 1) AS percent_of_catalogue
FROM cumulative WHERE cumulative_revenue - revenue < 0.8 * total_revenue;

-- END OF PROJECT
