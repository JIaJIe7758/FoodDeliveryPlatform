-- The data.sql of D2 creates only 240 orders, so, with so few rows the PostgreSQL optimizer
-- ignores the indexes because reading the whole table costs less.
-- We followed the same logic as in the TP, indexes only pay off if we have around 10 000 rows.
-- So, this file follows the same logic as data.sql but we added for data, because of the reasons mentioned above.

-- Our decisions:
-- The tables that grow fastest in a realistic platform, are the orders, the reviews and the GPS points, and those are also the ones used by the heavier queries.
-- So, these were increased to around 10 000 rows each, so that the optimizer can use the indexes.
-- The orders were increased from 240 to 12 000
-- The reviews are now 10 000 because we decided in data.sql to have 1 review per order.
-- GPS points: 250 drivers with consent and 40 points each, so we have 10 000

-- Then, we also decided to increase the customers, drivers and restaurants to that it would be more realistic and proportinal, since we increased the orders, reviews and GPS points.
-- The customers go from 200 to now 2000 because had 6 orders per customer before.
-- The drivers used to be 50 and are now 500, and the restaurants used to be 20 and now 200.
-- We keep the logic that each restaurant has 5 dishes, so the menu items become 1000.

BEGIN;



--POPULATING "ACCOUNT" TABLE
INSERT INTO account (email, password, account_type)
SELECT
    'customer' || i || '@example.com',
    'hash',
    'customer'
FROM generate_series(1, 2000) AS i;

INSERT INTO account (email, password, account_type)
SELECT
    'driver' || i || '@example.com',
    'hash',
    'driver'
FROM generate_series(1, 500) AS i;

INSERT INTO account (email, password, account_type)
SELECT
    'restaurant' || i || '@example.com',
    'hash',
    'restaurant'
FROM generate_series(1, 200) AS i;

--SELECT * FROM account;

--POPULATING ('CUSTOMER_ACCOUNT', 'RESTAURANT_ACCOUNT', 'DRIVER_ACCOUNT') TABLES

INSERT INTO customer_account (customer_account_id, full_name, telephone, nif, marketing_consent)
SELECT
	account_id,
	'Customer' || account_id,
	'9' || LPAD(account_id::TEXT, 8, '0'),
	LPAD(account_id::TEXT, 9, '0'),
	CASE 
		WHEN RANDOM() < 0.5 THEN TRUE
		ELSE FALSE
	END
FROM account
WHERE account_type = 'customer';

--SELECT * FROM customer_account ;

INSERT INTO restaurant_account (restaurant_account_id, telephone, company_name, nif)
SELECT 
	 account_id,
    '9' || LPAD(account_id::TEXT, 8, '0'),
    'Restaurant Company ' || account_id,
    LPAD(account_id::TEXT, 9, '0')
FROM account
WHERE account_type = 'restaurant';

--SELECT * FROM restaurant_account;

INSERT INTO driver_account 
	(driver_account_id, full_name, telephone, 
	vehicle_type, availability, location_sharing_consent)
SELECT
    account_id,
    'Driver ' || account_id,
    '9' || LPAD(account_id::TEXT, 8, '0'),
    CASE WHEN account_id % 2 = 0 THEN 'motorcycle'
         ELSE 'bicycle' END,
    CASE WHEN account_id % 3 = 0 THEN 'offline'
         WHEN account_id % 3 = 1 THEN 'available'
         ELSE 'busy' END,
    account_id % 2 = 0
FROM account
WHERE account_type = 'driver';

--SELECT * FROM driver_account;

--POPULATING "ADDRESS" TABLE
INSERT INTO address
(
    customer_account_id,
    street,
    postal_code,
    city,
    latitude,
    longitude
)
SELECT
    customer_account_id,
    'Street ' || customer_account_id,
    '1000-' || LPAD((customer_account_id % 1000)::TEXT, 3, '0'),

    CASE
        WHEN customer_account_id % 5 = 0 THEN 'Lisbon'
        WHEN customer_account_id % 5 = 1 THEN 'Porto'
        WHEN customer_account_id % 5 = 2 THEN 'Setubal'
        WHEN customer_account_id % 5 = 3 THEN 'Coimbra'
        ELSE 'Braga'
    END,

    CASE
        WHEN customer_account_id % 5 = 0 THEN 38.7223
        WHEN customer_account_id % 5 = 1 THEN 41.1579
        WHEN customer_account_id % 5 = 2 THEN 38.5244
        WHEN customer_account_id % 5 = 3 THEN 40.2033
        ELSE 41.5454
    END,

    CASE
        WHEN customer_account_id % 5 = 0 THEN -9.1393
        WHEN customer_account_id % 5 = 1 THEN -8.6291
        WHEN customer_account_id % 5 = 2 THEN -8.8882
        WHEN customer_account_id % 5 = 3 THEN -8.4103
        ELSE -8.4265
    END

FROM customer_account;

--SELECT * FROM address;

--POPULATING "PAYMENT_METHOD" TABLE
INSERT INTO payment_method (customer_account_id, type, provider_token, display_label)
SELECT
	 customer_account_id,
    CASE
        WHEN customer_account_id % 2 = 0 THEN 'card'
        ELSE 'mbway'
    END,
    'token_' || customer_account_id,
    CASE
        WHEN customer_account_id % 2 = 0 THEN 'Visa'
        ELSE 'MB WAY'
    END
FROM customer_account;

--SELECT * FROM payment_method;

--POPULATING "FOOD_TYPE" TABLE
INSERT INTO food_type (name)
VALUES 
	('Portuguese'),
	('Italian'),
	('Chinese'),
	('Japanese'),
	('American');

--SELECT * FROM food_type;

--POPULATING "RESTAURANT" TABLE
INSERT INTO restaurant (
    restaurant_account_id,
    food_type_id,
    name,
    telephone,
    street,
    postal_code,
    city,
    latitude,
    longitude,
    delivery_fee,
    status
)
SELECT
    restaurant_account_id,
    (restaurant_account_id % 5) + 1,
    'Restaurant ' || restaurant_account_id,
    telephone,
    'Street ' || restaurant_account_id,
    '1000-' || LPAD((restaurant_account_id % 1000)::TEXT, 3, '0'),
    CASE
        WHEN restaurant_account_id % 5 = 0 THEN 'Lisbon'
        WHEN restaurant_account_id % 5 = 1 THEN 'Porto'
        WHEN restaurant_account_id % 5 = 2 THEN 'Setubal'
        WHEN restaurant_account_id % 5 = 3 THEN 'Coimbra'
        ELSE 'Braga'
    END,
    CASE
        WHEN restaurant_account_id % 5 = 0 THEN 38.7223
        WHEN restaurant_account_id % 5 = 1 THEN 41.1579
        WHEN restaurant_account_id % 5 = 2 THEN 38.5244
        WHEN restaurant_account_id % 5 = 3 THEN 40.2033
        ELSE 41.5454
     END,

     CASE
        WHEN restaurant_account_id % 5 = 0 THEN -9.1393
        WHEN restaurant_account_id % 5 = 1 THEN -8.6291
        WHEN restaurant_account_id % 5 = 2 THEN -8.8882
        WHEN restaurant_account_id % 5 = 3 THEN -8.4103
        ELSE -8.4265
 	 END,
    ROUND((1 + RANDOM() * 4)::NUMERIC, 2),
    CASE
        WHEN restaurant_account_id % 5 = 0 THEN 'inactive'
        ELSE 'active'
    END
FROM restaurant_account;

--SELECT * FROM restaurant;

--POPULATING "MENU_ITEM" TABLE
INSERT INTO menu_item (
    restaurant_id,
    name,
    category,
    price,
    is_available
)
SELECT
    restaurant.restaurant_id,
    
    CASE
        WHEN food_type.name = 'Portuguese' THEN
            CASE generate_series
                WHEN 1 THEN 'Bacalhau'
                WHEN 2 THEN 'Francesinha'
                WHEN 3 THEN 'Bifana'
                WHEN 4 THEN 'Caldo Verde'
                ELSE 'Pastel de Nata'
            END
        WHEN food_type.name = 'Italian' THEN
            CASE generate_series
                WHEN 1 THEN 'Pizza'
                WHEN 2 THEN 'Lasagna'
                WHEN 3 THEN 'Carbonara'
                WHEN 4 THEN 'Risotto'
                ELSE 'Tiramisu'
            END
        WHEN food_type.name = 'Chinese' THEN
            CASE generate_series
                WHEN 1 THEN 'Fried Rice'
                WHEN 2 THEN 'Dumplings'
                WHEN 3 THEN 'Noodles'
                WHEN 4 THEN 'Peking Duck'
                ELSE 'Milk Tea'
            END
        WHEN food_type.name = 'Japanese' THEN
            CASE generate_series
                WHEN 1 THEN 'Sushi'
                WHEN 2 THEN 'Ramen'
                WHEN 3 THEN 'Tempura'
                WHEN 4 THEN 'Udon'
                ELSE 'Mochi'
            END
        WHEN food_type.name = 'American' THEN
            CASE generate_series
                WHEN 1 THEN 'Burger'
                WHEN 2 THEN 'Hot Dog'
                WHEN 3 THEN 'BBQ Ribs'
                WHEN 4 THEN 'Chicken Wings'
                ELSE 'Cheesecake'
            END
    END,
    CASE
        WHEN generate_series = 5 THEN 'Dessert'
        ELSE 'Main Course'
    END,
    ROUND((5 + RANDOM() * 15)::NUMERIC, 2),
    RANDOM() < 0.8
FROM restaurant,
     generate_series(1, 5),
     food_type
WHERE restaurant.food_type_id = food_type.food_type_id;

--SELECT * FROM menu_item;

--POPULATING "PROMOTION" TABLE
INSERT INTO promotion (
    restaurant_id,
    type,
    value,
    coupon_code,
    start_date,
    end_date
)
VALUES
(NULL, 'percentage', 15.00, 'WELCOME15', '2026-01-01', '2026-12-31'),
(NULL, 'percentage', 25.00, 'SUMMER25', '2026-06-01', '2026-08-31'),
(NULL, 'percentage', 30.00, 'CHRISTMAS30', '2026-12-01', '2026-12-31'),
(NULL, 'percentage', 10.00, 'SPRING10', '2026-03-01', '2026-05-31'),
(NULL, 'percentage', 15.00, 'AUTUMN15', '2026-09-01', '2026-11-30'),
(NULL, 'percentage', 20.00, 'WEEKEND20', '2026-07-04', '2026-07-05'),
(NULL, 'percentage', 50.00, 'FLASH50', '2026-08-15', '2026-08-16'),
(NULL, 'percentage', 12.00, 'STUDENT12', '2026-01-01', '2026-12-31'),
(NULL, 'fixed-amount', 3.00, 'SAVE3', '2026-01-01', '2026-03-31'),
(NULL, 'fixed-amount', 7.00, 'SAVE7', '2026-04-01', '2026-06-30'),
(NULL, 'fixed-amount', 10.00, 'SAVE10', '2026-07-01', '2026-09-30'),
(NULL, 'fixed-amount', 15.00, 'SAVE15', '2026-10-01', '2026-12-31'),
(NULL, 'fixed-amount', 2.00, 'FIRSTORDER2', '2026-01-01', '2026-12-31'),
(NULL, 'fixed-amount', 5.00, 'HOLIDAY5', '2026-12-20', '2026-12-31'),
(NULL, 'fixed-amount', 8.00, 'SPECIAL8', '2026-05-01', '2026-05-15');

--SELECT * FROM promotion;

--SEED FOR "CUSTOMER_ORDER" TABLE
CREATE TEMP TABLE tmp_order_seed ON COMMIT DROP AS
WITH
customers AS (
    SELECT customer_account_id,
           ROW_NUMBER() OVER (ORDER BY customer_account_id) AS rn
    FROM customer_account
    WHERE EXISTS (SELECT 1 FROM payment_method pm
                  WHERE pm.customer_account_id = customer_account.customer_account_id)
),
restaurants AS (
    SELECT restaurant_id, delivery_fee,
           ROW_NUMBER() OVER (ORDER BY restaurant_id) AS rn
    FROM restaurant r
    WHERE EXISTS (SELECT 1 FROM menu_item mi WHERE mi.restaurant_id = r.restaurant_id)
),
drivers AS (
    SELECT driver_account_id,
           ROW_NUMBER() OVER (ORDER BY driver_account_id) AS rn
    FROM driver_account
),
counts AS (
    SELECT (SELECT COUNT(*) FROM customers) AS nc,
           (SELECT COUNT(*) FROM restaurants) AS nr,
           (SELECT COUNT(*) FROM drivers) AS nd
),

-- In D2 we decided the status with the ranges (1-200 delivered, 201-220 cancelled, 221-240 placed.)
-- But now, since we have 12 000 orders, that would make 11 780 orders "placed", so we need to changed it to maintain 
-- the logic that we had before.
-- if we do (i%12) we will be able to have in every group of 12 orders, 10 delivered and 1 cancelled, and 1 placed,
-- which follows a similar logic as before.

seed AS (
    SELECT i,
           CASE
               WHEN i % 12 = 0  THEN 'placed'
               WHEN i % 12 = 11 THEN 'cancelled'
               ELSE 'delivered'
           END AS status
    FROM generate_series(1, 12000) AS gs(i)
)

SELECT
    gs.i AS seed_no,
    c.customer_account_id,
    r.restaurant_id,
-- Delivered always has a driver, and on the cancelled half have a driver because it was cancelled after the driver was assigned.
    CASE
        WHEN gs.status = 'delivered' THEN d.driver_account_id
        WHEN gs.status = 'cancelled' AND (gs.i / 12) % 2 = 0 THEN d.driver_account_id
        ELSE NULL
    END AS driver_account_id,
    pm.payment_method_id,
    mi.menu_item_id,
    mi.price AS unit_price,
    (1 + gs.i % 3)::INTEGER AS quantity,
    r.delivery_fee,
    CASE
        WHEN gs.i % 4 = 0 THEN p_pct.promotion_id
        WHEN gs.i % 7 = 0 THEN p_fixed.promotion_id
        ELSE NULL
    END AS promotion_id,
    gs.status,
-- We keep the rule of one order every 30 minutes, so we have to change the starting day to January
-- 240 orders in 30 minutes is 5 days, but now we have 12 000 orders, which means 250 days, and if we stayed with october,
-- the coupons would expire.
    TIMESTAMP '2026-01-01 08:00:00' + gs.i * INTERVAL '30 minutes' AS placed_at,
    CASE WHEN gs.status = 'delivered' THEN
        TIMESTAMP '2026-01-01 08:00:00' + gs.i * INTERVAL '30 minutes'
        + (20 + gs.i % 55) * INTERVAL '1 minute'
    ELSE NULL END AS delivered_at,
    ('Test delivery address ' || gs.i)::VARCHAR(255) AS delivery_address
FROM seed gs
CROSS JOIN counts ct
JOIN customers c ON c.rn = ((gs.i - 1) % NULLIF(ct.nc, 0)) + 1
JOIN restaurants r ON r.rn = ((gs.i - 1) % NULLIF(ct.nr, 0)) + 1
LEFT JOIN drivers d ON d.rn = ((gs.i - 1) % NULLIF(ct.nd, 0)) + 1
JOIN LATERAL (
    SELECT payment_method_id
    FROM payment_method
    WHERE customer_account_id = c.customer_account_id
    ORDER BY payment_method_id LIMIT 1
) pm ON true
-- We use OFFSET to skip the first n rows of the result and then LIMIT 1 takes the next one. The dishes are ordered 
--with the available ones first, then by id
JOIN LATERAL (
    SELECT menu_item_id, price
    FROM menu_item
    WHERE restaurant_id = r.restaurant_id
    ORDER BY is_available DESC, menu_item_id
    OFFSET CASE WHEN gs.status = 'placed' THEN 0 ELSE ((gs.i - 1) / ct.nr) % 4 END
    LIMIT 1
) mi ON TRUE
LEFT JOIN LATERAL (
    SELECT promotion_id FROM promotion
    WHERE restaurant_id IS NULL AND type = 'percentage'
      AND start_date <= DATE '2026-01-01'
      AND end_date >= DATE '2026-12-31'
    ORDER BY promotion_id LIMIT 1
) p_pct ON TRUE
LEFT JOIN LATERAL (
    SELECT promotion_id FROM promotion
    WHERE restaurant_id IS NULL AND type = 'fixed-amount'
      AND value <= 2
      AND start_date <= DATE '2026-01-01'
      AND end_date >= DATE '2026-12-31'
    ORDER BY promotion_id LIMIT 1
) p_fixed ON TRUE;

-- POPULATING "CUSTOMER_ORDER" TABLE
-- total_amount is the FINAL price: items + delivery_fee - discount_amount.
INSERT INTO customer_order (
    customer_account_id, restaurant_id, driver_account_id, promotion_id,
    payment_method_id, payment_status, total_amount, delivery_fee,
    delivery_address, status, placed_at, delivered_at, discount_amount
)
SELECT
    s.customer_account_id,
    s.restaurant_id,
    s.driver_account_id,
    s.promotion_id,
    s.payment_method_id,
    CASE WHEN s.status = 'delivered' THEN 'paid' ELSE 'pending' END,
    ROUND(s.quantity * s.unit_price + s.delivery_fee - calc.discount, 2),
    s.delivery_fee,
    s.delivery_address,
    s.status,
    s.placed_at,
    s.delivered_at,
    calc.discount
FROM tmp_order_seed s
LEFT JOIN promotion p ON p.promotion_id = s.promotion_id
CROSS JOIN LATERAL (
    SELECT CASE
        WHEN p.type = 'percentage' THEN ROUND(s.quantity * s.unit_price * p.value / 100, 2)
        WHEN p.type = 'fixed-amount' THEN LEAST(p.value, s.quantity * s.unit_price)
        ELSE 0::NUMERIC
    END AS discount
) calc;

--SELECT * FROM customer_order;

-- POPULATING "ORDER_ITEM" TABLE
INSERT INTO order_item (order_id, menu_item_id, quantity, unit_price)
SELECT o.order_id, s.menu_item_id, s.quantity, s.unit_price
FROM tmp_order_seed s
JOIN customer_order o
  ON o.placed_at = s.placed_at
 AND o.customer_account_id = s.customer_account_id
 AND o.delivery_address = s.delivery_address;

-- POPULATING "REVIEW" TABLE
-- With 12 000 orders almost every review would have 4 stars, so they are spread now
INSERT INTO review (order_id, restaurant_rating, driver_rating, comment, created_at)
SELECT
    o.order_id,
    CASE WHEN s.seed_no % 11 = 0 THEN 1
         WHEN s.seed_no % 9 = 0  THEN 2
         WHEN s.seed_no % 2 = 0  THEN 5
         ELSE 4 END,
    CASE WHEN s.seed_no % 10 = 0 THEN 3
         WHEN s.seed_no % 3 = 0  THEN 5
         ELSE 4 END,
    'Review for test order ' || s.seed_no,
    s.delivered_at + INTERVAL '1 hour'
FROM tmp_order_seed s
JOIN customer_order o
  ON o.placed_at = s.placed_at
 AND o.customer_account_id = s.customer_account_id
 AND o.delivery_address = s.delivery_address
WHERE s.status = 'delivered';

-- POPULATING "DRIVER_LOCATION" TABLE
-- Only drivers who have consented to location sharing.
-- In d2 the position depended only on the driver so all the points of a driver are exactly in the same place. 
-- But 40 points in the same spot would mean the driver never moves. So + g.i * 0.0001" moves each point a little.
-- at most 0.004 degrees, as a driver moving in the city.
INSERT INTO driver_location (driver_account_id, latitude, longitude, location_time)
SELECT
    d.driver_account_id,
    ROUND((38.70 + (d.driver_account_id % 20) * 0.002 + g.i * 0.0001)::NUMERIC, 6),
    ROUND((-9.15 + (d.driver_account_id % 20) * 0.002 + g.i * 0.0001)::NUMERIC, 6),
    CURRENT_TIMESTAMP - (g.i * INTERVAL '10 minutes')
FROM driver_account d
CROSS JOIN generate_series(1, 40) AS g(i)
WHERE d.location_sharing_consent = TRUE;


COMMIT;

analyze;

SELECT COUNT(*) FROM customer_order;
SELECT COUNT(*) FROM order_item;
SELECT COUNT(*) FROM review;
SELECT COUNT(*) FROM driver_location;









