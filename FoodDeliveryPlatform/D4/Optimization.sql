--Q3
--Original: PostgreSQL Q5 -- MongoDB Q5
--Which menu items are the best-sellers and what is their food type?

-- Rewritten to aggregate units sold from delivered orders by menu item
-- before joining the menu_item, restaurant, and food_type tables.
-- This reduces the number of rows processed by those joins.
WITH sales_by_item AS (
    SELECT
        oi.menu_item_id,
        SUM(oi.quantity) AS units_sold
    FROM order_item oi
    JOIN customer_order o ON o.order_id = oi.order_id
    WHERE o.status = 'delivered'
    GROUP BY oi.menu_item_id
)
SELECT
    mi.name AS menu_item,
    ft.name AS food_type,
    s.units_sold
FROM sales_by_item s
JOIN menu_item mi ON mi.menu_item_id = s.menu_item_id
JOIN restaurant r ON r.restaurant_id = mi.restaurant_id
JOIN food_type ft ON ft.food_type_id = r.food_type_id
ORDER BY s.units_sold DESC
LIMIT 10;


--Q5
--Original: PostgreSQL Q7 -- MongoDB Q7
--Which available menu items were never ordered?

--Not rewritten, uses index on order_item
SELECT mi.name, mi.price, r.name AS restaurant
FROM menu_item mi
JOIN restaurant r ON r.restaurant_id = mi.restaurant_id
WHERE mi.is_available = TRUE AND NOT EXISTS (SELECT*
FROM order_item oi
WHERE oi.menu_item_id = mi.menu_item_id);


--Q6
--Original: PostgreSQL Q8 -- MongoDB Q8
--Which restaurants have the most negative reviews (1 or 2 stars)?

-- Rewritten to count negative reviews by restaurant ID before joining
-- the restaurant table to retrieve each restaurant's name.
WITH reviews_by_restaurant AS (
    SELECT
        o.restaurant_id,
        COUNT(*) AS negative_reviews
    FROM review rv
    JOIN customer_order o ON o.order_id = rv.order_id
    WHERE rv.restaurant_rating <= 2
    GROUP BY o.restaurant_id
)
SELECT
    r.name AS restaurant,
    rr.negative_reviews
FROM reviews_by_restaurant rr
JOIN restaurant r ON r.restaurant_id = rr.restaurant_id
ORDER BY rr.negative_reviews DESC;


--Q8
--Original: PostgreSQL Q11 -- MongoDB Q10
--What revenue was lost to cancellations and at what stage did it happen?
--When no driver is assigned that means that the order was cancelled before the delivery started.

--Not rewritten, uses partial index on customer_order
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



--Q10
--Original: PostgreSQL Q16 -- MongoDB Q12
--Latest position of each driver that is online and shares their location

-- Rewritten to compute the latest location time for all drivers in one aggregation.
SELECT
    d.full_name,
    dl.latitude,
    dl.longitude,
    dl.location_time
FROM driver_account d
JOIN (
    SELECT
        driver_account_id,
        MAX(location_time) AS latest_time
    FROM driver_location
    GROUP BY driver_account_id
) latest ON latest.driver_account_id = d.driver_account_id
JOIN driver_location dl
    ON dl.driver_account_id = latest.driver_account_id
   AND dl.location_time = latest.latest_time
WHERE d.availability <> 'offline'
  AND d.location_sharing_consent = TRUE;







