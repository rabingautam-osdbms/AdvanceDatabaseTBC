-- Khaja Express · the slide questions in SQL. Every query runs unchanged in MySQL AND PostgreSQL.
-- The answers in the comments were printed by MySQL and PostgreSQL, and MongoDB gave the same ones.
-- The MongoDB version of each question is in ../khaja_queries.js.

-- 1 · The 5 biggest orders in Pokhara
--     → 104875, 149997, 164506, 180822 (all Crust Corner, 2450), then 114847 (Crust Corner, 2390)
SELECT order_id, restaurant, amount
FROM   orders
WHERE  city = 'Pokhara'
ORDER  BY amount DESC, order_id
LIMIT  5;

-- 2 · The schema test: save a field the table does not have
--     MySQL      → ERROR 1054 (42S22): Unknown column 'note' in 'field list'
--     PostgreSQL → ERROR:  column "note" of relation "orders" does not exist
--     MongoDB    → saved: { acknowledged: true, insertedId: ObjectId('…') }
-- INSERT INTO orders (order_id, customer, amount, note)
-- VALUES (200001, 'Your Name', 260, 'extra achar please');

-- 3 · Delivered orders and revenue per city  (MongoDB: $match → $group → $sort)
--     → Kathmandu 31864 / 18671940 · Pokhara 13080 / 7672930 · Lalitpur 15096 / 5826600 · Bhaktapur 7446 / 4713620
--       Butwal 6613 / 3977490 · Biratnagar 6491 / 3742980 · Chitwan 6397 / 3398000 · Dharan 6555 / 2638510
SELECT city, COUNT(*) AS orders, SUM(amount) AS revenue
FROM   orders
WHERE  status = 'delivered'
GROUP  BY city
ORDER  BY revenue DESC;

-- 4 · Top 5 restaurants by revenue, with name and city from the restaurants table  (MongoDB: $lookup)
--     → Crust Corner (Pokhara) 2738800 · Grill Gully (Chitwan) 1868010 · Oven Story Nepal (Bhaktapur) 1778600
--       Pizza Pahad (Kathmandu) 1748930 · Slice of Himalaya (Kathmandu) 1731860
SELECT r.name AS restaurant, r.city, SUM(o.amount) AS revenue
FROM   orders o
JOIN   restaurants r ON r.restaurant_id = o.restaurant_id
WHERE  o.status = 'delivered'
GROUP  BY r.restaurant_id, r.name, r.city
ORDER  BY revenue DESC
LIMIT  5;

-- 5 · Orders from Rs 500 to 1,000  (MongoDB: { amount: { $gte: 500, $lte: 1000 } })   → 33317
SELECT COUNT(*) AS orders FROM orders WHERE amount BETWEEN 500 AND 1000;

-- 6 · Orders on New Year's Eve 2025, Nepal time   → 409
SELECT COUNT(*) AS orders FROM orders
WHERE  ordered_at >= '2025-12-31' AND ordered_at < '2026-01-01';

-- 7 · Busiest hours of the day   → 20:00 11889 · 19:00 11049 · 13:00 9634 · 18:00 8313 · 12:00 7849
--     The SQL tables keep Nepal local time, so no time zone is needed here.
--     MongoDB stores UTC, so it needs  timezone: "Asia/Kathmandu"  to get the same hours.
SELECT EXTRACT(HOUR FROM ordered_at) AS hour, COUNT(*) AS orders
FROM   orders
GROUP  BY EXTRACT(HOUR FROM ordered_at)
ORDER  BY orders DESC
LIMIT  5;

-- 8 · Missing values: blank CSV cells became NULL in SQL, and missing fields in MongoDB
--     coupon used → 13082   ·   no rating → 32568
SELECT COUNT(*) AS orders FROM orders WHERE coupon IS NOT NULL;
SELECT COUNT(*) AS orders FROM orders WHERE rating IS NULL;

-- Try it: "most-ordered item" is easy in MongoDB ($unwind on the items array),
-- but hard here because items is one text column like 'Bara|Yomari'.
-- That is why the SQL design on the slides uses a separate order_items table.
