--Baseline queries

--Question 3 -- MongoDB Q3
--Who are the top drivers? Considering their delivered orders and their average driver rating.
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.driver_account_id,
d.full_name,
COUNT(o.order_id) AS delivered_orders,
ROUND(AVG(r.driver_rating),2) AS avg_driver_rating
FROM driver_account d
JOIN customer_order o ON o.driver_account_id=d.driver_account_id
LEFT JOIN review r ON r.order_id= o.order_id
WHERE o.status='delivered'
GROUP BY d.driver_account_id, d.full_name
ORDER BY delivered_orders DESC
LIMIT 10;

--Question 4 -- MongoDB Q4
--Which restaurant have the most revenue and completed orders?
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.restaurant_id,
r.name AS restaurant,
ra.company_name,
COUNT(o.order_id) AS completed_orders,
SUM(o.total_amount) AS revenue
FROM restaurant r
JOIN restaurant_account ra ON ra.restaurant_account_id = r.restaurant_account_id
JOIN customer_order o ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'delivered'
GROUP BY r.restaurant_id, r.name, ra.company_name
ORDER BY revenue DESC;

--Question 5 -- MongoDB Q5
--Which menu items are the best-sellers and what is their food type?
EXPLAIN (ANALYZE, BUFFERS)
SELECT mi.name AS menu_item,
ft.name AS food_type,
SUM(oi.quantity) AS units_sold
FROM menu_item mi
JOIN order_item oi ON oi.menu_item_id = mi.menu_item_id
JOIN customer_order o ON o.order_id = oi.order_id
JOIN restaurant r ON r.restaurant_id = mi.restaurant_id
JOIN food_type ft ON ft.food_type_id = r.food_type_id
WHERE o.status = 'delivered'
GROUP BY mi.menu_item_id, mi.name, ft.name
ORDER BY units_sold DESC
LIMIT 10;

--Question 6 -- MongoDB Q6
-- What is the average delivery time per restaurant, from slowest to fastest.
--Delivered_at and placed_at give us a time interval
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.name AS restaurant,
AVG(o.delivered_at-o.placed_at) AS avg_delivery_time
FROM restaurant r
JOIN customer_order o ON o.restaurant_id = r.restaurant_id
WHERE o.status = 'delivered'
GROUP BY r.restaurant_id, r.name
ORDER BY avg_delivery_time DESC;

--Question 7 -- MongoDB Q7
--Which available menu items were never ordered?
EXPLAIN (ANALYZE, BUFFERS)
SELECT mi.name, mi.price, r.name AS restaurant
FROM menu_item mi
JOIN restaurant r ON r.restaurant_id = mi.restaurant_id
WHERE mi.is_available = TRUE AND NOT EXISTS (SELECT*
FROM order_item oi
WHERE oi.menu_item_id = mi.menu_item_id);

--Question 8 -- MongoDB Q8
--Which restaurants have the most negative reviews (1 or 2 stars)?
EXPLAIN (ANALYZE, BUFFERS)
SELECT r.name AS restaurant, COUNT(*) AS negative_reviews
FROM review rv
JOIN customer_order o ON o.order_id = rv.order_id
JOIN restaurant r ON r.restaurant_id = o.restaurant_id
WHERE rv.restaurant_rating <= 2
GROUP BY r.restaurant_id, r.name
ORDER BY negative_reviews DESC;


--Question 10 -- MongoDB Q9
--Which drivers have a consistent top service of at least 5 five-star ratings on delivered orders?
EXPLAIN (ANALYZE, BUFFERS)
SELECT d.driver_account_id,
d.full_name,
COUNT(*) AS five_star_deliveries
FROM driver_account d
JOIN customer_order o ON o.driver_account_id = d.driver_account_id
JOIN review r ON r.order_id = o.order_id
WHERE o.status = 'delivered' AND r.driver_rating = 5
GROUP BY d.driver_account_id, d.full_name
HAVING COUNT(*) >= 5
ORDER BY five_star_deliveries DESC;


--Question 11 -- MongoDB Q10
--What revenue was lost to cancellations and at what stage did it happen?
--When no driver is assigned that means that the order was cancelled before the delivery started.
EXPLAIN (ANALYZE, BUFFERS)
SELECT CASE WHEN o.driver_account_id IS null
THEN 'Before driver assigned'
ELSE 'After driver assigned' END AS cancellation_stage,
COUNT(*) AS cancelled_orders,
SUM(o.total_amount) AS lost_revenue
FROM customer_order o
WHERE o.status = 'cancelled'
GROUP BY CASE WHEN o.driver_account_id IS null
THEN 'Before driver assigned'
ELSE 'After driver assigned' END;


-- New Question -- MongoDB Q11
-- Number of GPS points per courier and dates of the first and last record.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    d.full_name AS driver,
    COUNT(*) AS gps_points,
    MIN(dl.location_time) AS first_time,
    MAX(dl.location_time) AS last_time
FROM driver_location AS dl
JOIN driver_account AS d
    ON d.driver_account_id = dl.driver_account_id
GROUP BY d.driver_account_id, d.full_name
ORDER BY gps_points DESC;



--Question 16 -- MongoDB Q12
--Latest position of each driver that is online and shares their location
EXPLAIN (ANALYZE, BUFFERS)
SELECT 
	d.full_name, 
	dl.latitude, 
	dl.longitude, 
	dl.location_time
FROM driver_account d
JOIN driver_location dl ON dl.driver_account_id = d.driver_account_id
WHERE d.availability <> 'offline'
AND d.location_sharing_consent = TRUE
AND dl.location_time = (SELECT MAX(dl2.location_time) 
FROM driver_location dl2 
WHERE dl2.driver_account_id = d.driver_account_id);

