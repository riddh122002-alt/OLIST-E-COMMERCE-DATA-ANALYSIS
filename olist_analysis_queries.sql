/* =====================================================================
   OLIST E-COMMERCE | BUSINESS ANALYSIS (15 queries)
   Run on the CLEAN tables: customers, orders, order_items,
   order_payments, order_reviews, products, sellers, geolocation.
   Run each query on its own (select it, then Ctrl+Enter).
   Under each query, write one line "FINDING:" after you see the result.
   ===================================================================== */
USE olist;


/* ---------------- LEVEL 1: WARM-UP ---------------- */

-- Q1. How many orders are there in each order status, and what % of the total is each?
-- Concepts: GROUP BY, COUNT, percentage using a window SUM
SELECT order_status,
       COUNT(*) AS orders,
       ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS pct_of_total
FROM orders
GROUP BY order_status
ORDER BY orders DESC;
-- FINDING:


-- Q2. What is the total revenue and total freight (shipping) for the business?
-- Concepts: SUM
SELECT ROUND(SUM(price), 2)         AS total_revenue,
       ROUND(SUM(freight_value), 2) AS total_freight,
       ROUND(SUM(freight_value) * 100 / SUM(price), 2) AS freight_pct_of_revenue
FROM order_items;
-- FINDING:


-- Q3. Which 10 product categories (English names) earn the most revenue?
-- Concepts: JOIN, GROUP BY, ORDER BY, LIMIT
SELECT p.category_name_english AS category,
       ROUND(SUM(i.price), 2)  AS revenue,
       COUNT(*)                AS items_sold
FROM order_items i
JOIN products p ON p.product_id = i.product_id
GROUP BY p.category_name_english
ORDER BY revenue DESC
LIMIT 10;
-- FINDING:


-- Q4. Which payment type is used most, and what is the average payment value of each?
-- Concepts: GROUP BY, AVG
SELECT payment_type,
       COUNT(*)                     AS payments,
       ROUND(AVG(payment_value), 2) AS avg_payment_value,
       ROUND(SUM(payment_value), 2) AS total_value
FROM order_payments
GROUP BY payment_type
ORDER BY payments DESC;
-- FINDING:


/* ---------------- LEVEL 2: BUSINESS TRENDS ---------------- */

-- Q5. What is the monthly revenue and number of orders?
-- Concepts: DATE_FORMAT, JOIN, GROUP BY
SELECT DATE_FORMAT(o.purchase_ts, '%Y-%m') AS order_month,
       COUNT(DISTINCT o.order_id)          AS orders,
       ROUND(SUM(i.price), 2)              AS revenue
FROM orders o
JOIN order_items i ON i.order_id = o.order_id
GROUP BY order_month
ORDER BY order_month;
-- FINDING:


-- Q6. What is the average delivery time (days) per customer state? Which is slowest?
-- Concepts: JOIN, AVG, WHERE filters (use only valid, delivered orders)
SELECT c.state,
       ROUND(AVG(o.delivery_days), 1) AS avg_delivery_days,
       COUNT(*)                       AS delivered_orders
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.delivery_days IS NOT NULL
  AND o.is_date_valid = 1
GROUP BY c.state
ORDER BY avg_delivery_days DESC;
-- FINDING:


-- Q7. What % of delivered orders arrived later than the estimated date?
-- Concepts: CASE WHEN, comparing two dates
SELECT COUNT(*) AS delivered_orders,
       SUM(CASE WHEN delivered_customer_date > estimated_delivery_date THEN 1 ELSE 0 END) AS late_orders,
       ROUND(SUM(CASE WHEN delivered_customer_date > estimated_delivery_date THEN 1 ELSE 0 END)
             * 100 / COUNT(*), 2) AS late_pct
FROM orders
WHERE order_status = 'delivered'
  AND delivered_customer_date IS NOT NULL;
-- FINDING:


-- Q8. Average review score per product category: which 5 categories are worst?
-- Concepts: JOIN 3 tables, HAVING (ignore categories with very few reviews)
-- Note: an order with 2 items counts its review once per item. Fine for this project.
SELECT p.category_name_english AS category,
       ROUND(AVG(r.review_score), 2) AS avg_score,
       COUNT(*)                      AS reviews
FROM order_items i
JOIN products p      ON p.product_id = i.product_id
JOIN order_reviews r ON r.order_id   = i.order_id
GROUP BY p.category_name_english
HAVING COUNT(*) >= 20
ORDER BY avg_score ASC
LIMIT 5;
-- FINDING:


/* ---------------- LEVEL 3: CUSTOMERS & SELLERS ---------------- */

-- Q9. Top 10 customers by total spending.
-- Concepts: group by customer_unique_id (the real person), NOT customer_id (one per order)
SELECT c.customer_unique_id,
       COUNT(DISTINCT o.order_id) AS orders,
       ROUND(SUM(i.price), 2)     AS total_spent
FROM customers c
JOIN orders o      ON o.customer_id = c.customer_id
JOIN order_items i ON i.order_id    = o.order_id
GROUP BY c.customer_unique_id
ORDER BY total_spent DESC
LIMIT 10;
-- FINDING:


-- Q10. What is the repeat customer rate (% of customers with more than 1 order)?
-- Concepts: CTE
-- Note: our data is a 5,000-order random sample, so this rate will look much lower
-- than the real business. Mention this in your README.
WITH customer_orders AS (
    SELECT c.customer_unique_id,
           COUNT(DISTINCT o.order_id) AS n_orders
    FROM customers c
    JOIN orders o ON o.customer_id = c.customer_id
    GROUP BY c.customer_unique_id
)
SELECT COUNT(*)                                       AS total_customers,
       SUM(CASE WHEN n_orders > 1 THEN 1 ELSE 0 END)  AS repeat_customers,
       ROUND(SUM(CASE WHEN n_orders > 1 THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS repeat_rate_pct
FROM customer_orders;
-- FINDING:


-- Q11. Top 10 sellers by revenue, with their average review score.
-- Concepts: two CTEs, JOIN, LEFT JOIN
WITH seller_revenue AS (
    SELECT seller_id,
           ROUND(SUM(price), 2)       AS revenue,
           COUNT(DISTINCT order_id)   AS orders
    FROM order_items
    GROUP BY seller_id
),
seller_score AS (
    SELECT i.seller_id,
           ROUND(AVG(r.review_score), 2) AS avg_score
    FROM order_items i
    JOIN order_reviews r ON r.order_id = i.order_id
    GROUP BY i.seller_id
)
SELECT sr.seller_id, s.city, s.state, sr.revenue, sr.orders, ss.avg_score
FROM seller_revenue sr
JOIN sellers s            ON s.seller_id  = sr.seller_id
LEFT JOIN seller_score ss ON ss.seller_id = sr.seller_id
ORDER BY sr.revenue DESC
LIMIT 10;
-- FINDING:


/* ---------------- LEVEL 4: WINDOW FUNCTIONS ---------------- */

-- Q12. Top 3 product categories by revenue inside EACH customer state.
-- Concepts: RANK() OVER (PARTITION BY ...), two CTEs
WITH category_state AS (
    SELECT c.state,
           p.category_name_english AS category,
           ROUND(SUM(i.price), 2)  AS revenue
    FROM order_items i
    JOIN orders o    ON o.order_id    = i.order_id
    JOIN customers c ON c.customer_id = o.customer_id
    JOIN products p  ON p.product_id  = i.product_id
    GROUP BY c.state, p.category_name_english
),
ranked AS (
    SELECT state, category, revenue,
           RANK() OVER (PARTITION BY state ORDER BY revenue DESC) AS rnk
    FROM category_state
)
SELECT state, category, revenue, rnk
FROM ranked
WHERE rnk <= 3
ORDER BY state, rnk;
-- FINDING:


-- Q13. Monthly revenue with a RUNNING TOTAL (cumulative revenue).
-- Concepts: SUM() OVER (ORDER BY ...)
WITH monthly AS (
    SELECT DATE_FORMAT(o.purchase_ts, '%Y-%m') AS order_month,
           SUM(i.price) AS revenue
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    GROUP BY order_month
)
SELECT order_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(SUM(revenue) OVER (ORDER BY order_month), 2) AS running_total
FROM monthly
ORDER BY order_month;
-- FINDING:


-- Q14. Monthly revenue and % growth compared with the previous month.
-- Concepts: LAG()
WITH monthly AS (
    SELECT DATE_FORMAT(o.purchase_ts, '%Y-%m') AS order_month,
           SUM(i.price) AS revenue
    FROM orders o
    JOIN order_items i ON i.order_id = o.order_id
    GROUP BY order_month
)
SELECT order_month,
       ROUND(revenue, 2) AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY order_month), 2) AS prev_month_revenue,
       ROUND((revenue - LAG(revenue) OVER (ORDER BY order_month)) * 100
             / LAG(revenue) OVER (ORDER BY order_month), 2) AS growth_pct
FROM monthly
ORDER BY order_month;
-- FINDING:


/* ---------------- LEVEL 5: BONUS ---------------- */

-- Q15a. Do late deliveries cause bad reviews?
-- Compare late vs on-time orders: average score and % of bad reviews (score 1 or 2).
WITH order_flags AS (
    SELECT o.order_id,
           r.review_score,
           CASE WHEN o.delivered_customer_date > o.estimated_delivery_date THEN 1 ELSE 0 END AS is_late
    FROM orders o
    JOIN order_reviews r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.delivered_customer_date IS NOT NULL
)
SELECT CASE WHEN is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery,
       COUNT(*)                                             AS reviews,
       ROUND(AVG(review_score), 2)                          AS avg_score,
       SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END)   AS bad_reviews,
       ROUND(SUM(CASE WHEN review_score <= 2 THEN 1 ELSE 0 END) * 100 / COUNT(*), 2) AS bad_review_pct
FROM order_flags
GROUP BY is_late;
-- FINDING:


-- Q15b. Of ALL bad reviews (score 1 or 2), what % were for late deliveries?
WITH order_flags AS (
    SELECT o.order_id,
           r.review_score,
           CASE WHEN o.delivered_customer_date > o.estimated_delivery_date THEN 1 ELSE 0 END AS is_late
    FROM orders o
    JOIN order_reviews r ON r.order_id = o.order_id
    WHERE o.order_status = 'delivered'
      AND o.delivered_customer_date IS NOT NULL
)
SELECT COUNT(*)                                              AS total_bad_reviews,
       SUM(is_late)                                          AS bad_and_late,
       ROUND(SUM(is_late) * 100 / COUNT(*), 2)               AS pct_of_bad_reviews_that_were_late
FROM order_flags
WHERE review_score <= 2;
-- FINDING:


-- Q15c. (Optional) List 20 of those orders: bad review AND late.
SELECT o.order_id, r.review_score, o.estimated_delivery_date, o.delivered_customer_date,
       DATEDIFF(o.delivered_customer_date, o.estimated_delivery_date) AS days_late
FROM orders o
JOIN order_reviews r ON r.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND r.review_score <= 2
  AND o.delivered_customer_date > o.estimated_delivery_date
ORDER BY days_late DESC
LIMIT 20;
