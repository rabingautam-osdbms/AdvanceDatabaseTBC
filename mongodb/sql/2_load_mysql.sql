-- Khaja Express · load data/orders.csv into MySQL
-- Start the client from the mongodb folder with local files allowed:
--   mysql --local-infile=1 -u root -p khaja_express
-- (If MySQL says local data is disabled, run once as an admin:  SET GLOBAL local_infile = 1;)

LOAD DATA LOCAL INFILE 'data/orders.csv'
INTO TABLE orders
FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(order_id, @t, customer, city, area, restaurant_id, restaurant, cuisine, items, items_count,
 amount, delivery_fee, payment, status, @dm, @r, @c, rider, @v)
SET ordered_at   = STR_TO_DATE(LEFT(@t, 19), '%Y-%m-%dT%H:%i:%s'),  -- keep Nepal local time
    delivery_min = NULLIF(@dm, ''),                                  -- blank cell -> NULL
    rating       = NULLIF(@r, ''),
    coupon       = NULLIF(@c, ''),
    is_veg       = (@v = 'true');

SELECT COUNT(*) AS orders FROM orders;   -- 100000
