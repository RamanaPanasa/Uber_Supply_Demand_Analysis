-- ============================================================
-- ** UBER Data Analysis**
--  Ramana Panasa
-- ============================================================

CREATE DATABASE uber;
use uber;

# import cleaned excel data

-- ------------------------------------------------------------
-- Modify/Correct columns
-- ------------------------------------------------------------
SELECT * FROM uber_data_cleaned;
SELECT 'uber_data_cleaned' AS table_name, COUNT(*) AS rows_count FROM uber_data_cleaned;


ALTER TABLE uber_data_cleaned CHANGE `ï»¿Request_id` Request_id INT;


DESCRIBE uber_data_cleaned;


ALTER TABLE uber_data_cleaned ADD COLUMN Request_ts DATETIME;

UPDATE uber_data_cleaned
SET Request_ts = STR_TO_DATE(Request_timestamp, '%d/%m/%y %H:%i');


ALTER TABLE uber_data_cleaned ADD COLUMN Drop_ts DATETIME;

UPDATE uber_data_cleaned
SET Drop_timestamp = NULL
WHERE Drop_timestamp = 'NA';

UPDATE uber_data_cleaned
SET Drop_ts = STR_TO_DATE(Drop_timestamp, '%d/%m/%y %H:%i');

SELECT Request_timestamp, Drop_timestamp, request_ts, drop_ts
FROM uber_data_cleaned
limit 10;

SELECT COUNT(*) FROM uber_data_cleaned WHERE Request_timestamp IS NULL AND request_ts IS NULL;
SELECT COUNT(*) FROM uber_data_cleaned WHERE Drop_timestamp IS NULL AND drop_ts IS NULL;

ALTER TABLE uber_data_cleaned DROP COLUMN Request_timestamp;
ALTER TABLE uber_data_cleaned DROP COLUMN Drop_timestamp;

ALTER TABLE uber_data_cleaned CHANGE Request_ts Request_timestamp DATETIME;
ALTER TABLE uber_data_cleaned CHANGE Drop_ts Drop_timestamp DATETIME;

ALTER TABLE uber_data_cleaned MODIFY request_timestamp DATETIME AFTER Status;
ALTER TABLE uber_data_cleaned MODIFY drop_timestamp DATETIME AFTER request_timestamp;

-- ------------------------------------------------------------
SELECT * FROM uber_data_cleaned;


SELECT COUNT(*)
FROM uber_data_cleaned;

SELECT Status, COUNT(*)
FROM uber_data_cleaned
GROUP BY Status;

-- 1. Overall trip status breakdown
SELECT Status, COUNT(*) AS total_trips,
       ROUND(COUNT(*) * 100.0 / (SELECT COUNT(*) FROM uber_data_cleaned), 2) AS pct
FROM uber_data_cleaned
GROUP BY Status;

-- 2. Demand by pickup point
SELECT Pickup_point, COUNT(*) AS total_requests
FROM uber_data_cleaned
GROUP BY Pickup_point;

-- 3. Status breakdown by pickup point
SELECT Pickup_point, Status, COUNT(*) AS total
FROM uber_data_cleaned
GROUP BY Pickup_point, Status
ORDER BY Pickup_point, total DESC;

-- 4. Demand by hour of day
SELECT HOUR(Request_timestamp) AS request_hour, COUNT(*) AS total_requests
FROM uber_data_cleaned
GROUP BY request_hour
ORDER BY request_hour;

-- 5. Cancellation / No-Cars rate by hour
SELECT HOUR(Request_timestamp) AS request_hour,
       SUM(CASE WHEN Status = 'Cancelled' THEN 1 ELSE 0 END) AS cancelled,
       SUM(CASE WHEN Status = 'No Cars Available' THEN 1 ELSE 0 END) AS no_cars,
       COUNT(*) AS total_requests,
       ROUND(SUM(CASE WHEN Status != 'Trip Completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM uber_data_cleaned
GROUP BY request_hour
ORDER BY request_hour;

-- 6. Demand by day of week
SELECT day_name, COUNT(*) AS total_requests
FROM uber_data_cleaned
GROUP BY day_name
ORDER BY FIELD(day_name,'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday','Sunday');


-- 7. Driver performance — rides per driver
SELECT Driver_id, COUNT(*) AS total_rides
FROM uber_data_cleaned
WHERE Status = 'Trip Completed'
GROUP BY Driver_id
ORDER BY total_rides DESC
LIMIT 10;

-- 8. Average trip duration (completed trips only)
SELECT ROUND(AVG(TIMESTAMPDIFF(MINUTE, Request_timestamp, Drop_timestamp)), 1) AS avg_duration_min
FROM uber_data_cleaned
WHERE Status = 'Trip Completed';

-- 9. Trip duration by pickup point
SELECT Pickup_point,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, Request_timestamp, Drop_timestamp)), 1) AS avg_duration_min
FROM uber_data_cleaned
WHERE Status = 'Trip Completed'
GROUP BY Pickup_point;

-- 10. Weekday vs Weekend demand pattern
SELECT trip_date, Status, COUNT(*) AS total
FROM uber_data_cleaned
GROUP BY trip_date, Status;

-- 11. Peak failure window with hour and status
SELECT HOUR(Request_timestamp) AS request_hour, Pickup_point,
       SUM(CASE WHEN Status != 'Trip Completed' THEN 1 ELSE 0 END) AS failed_requests,
       COUNT(*) AS total_requests,
       ROUND(SUM(CASE WHEN Status != 'Trip Completed' THEN 1 ELSE 0 END) * 100.0 / COUNT(*), 2) AS failure_rate_pct
FROM uber_data_cleaned
GROUP BY request_hour, Pickup_point
ORDER BY failure_rate_pct DESC
LIMIT 10;
