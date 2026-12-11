DROP INDEX IF EXISTS idx_order_item_menu_item_id;
DROP INDEX IF EXISTS idx_customer_order_cancelled;
DROP INDEX IF EXISTS idx_order_item_sales;
DROP INDEX IF EXISTS idx_review_negative_order;
DROP INDEX IF EXISTS idx_driver_location_driver_time;

--Q5
CREATE INDEX idx_order_item_menu_item_id
ON order_item (menu_item_id);

--Q8
CREATE INDEX idx_customer_order_cancelled
ON customer_order (order_id)
INCLUDE (driver_account_id, total_amount)
WHERE status = 'cancelled';


--Q3
CREATE INDEX idx_order_item_sales
ON order_item (order_id)
INCLUDE (menu_item_id, quantity);

DROP INDEX IF EXISTS idx_order_item_sales; --No better execution time with this index


--Q6
CREATE INDEX idx_review_negative_order
ON review (order_id)
WHERE restaurant_rating <= 2;


--Q10
CREATE INDEX idx_driver_location_driver_time
ON driver_location (driver_account_id, location_time DESC);
