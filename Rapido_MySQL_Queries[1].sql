-- Rapido portfolio case study | MySQL 8+ | synthetic rides, NOT actual company data
CREATE DATABASE IF NOT EXISTS rapido_portfolio;
USE rapido_portfolio;
DROP TABLE IF EXISTS rides;
CREATE TABLE rides (
 ride_id VARCHAR(12) PRIMARY KEY, ride_date DATE NOT NULL, booking_hour TINYINT NOT NULL,
 city VARCHAR(40), ride_type VARCHAR(12), customer_id VARCHAR(12), captain_id VARCHAR(12),
 ride_status VARCHAR(30), distance_km DECIMAL(7,1), fare_inr DECIMAL(10,2),
 payment_mode VARCHAR(12), wait_minutes INT, rating DECIMAL(2,1) NULL, data_origin VARCHAR(20)
);
-- Import CSV using MySQL Workbench Table Data Import Wizard into rides.
-- If using LOAD DATA LOCAL INFILE, enable LOCAL INFILE on your own MySQL client/server.
-- Replace path with the absolute CSV path on your machine:
-- LOAD DATA LOCAL INFILE '/path/to/rapido_rides_2025_2026_SYNTHETIC.csv'
-- INTO TABLE rides FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"'
-- LINES TERMINATED BY '\r\n' IGNORE 1 LINES
-- (ride_id,ride_date,booking_hour,city,ride_type,customer_id,captain_id,ride_status,distance_km,fare_inr,payment_mode,wait_minutes,@rating,data_origin)
-- SET rating=NULLIF(@rating,'');

-- 01 | Data quality
SELECT COUNT(*) AS bookings,COUNT(DISTINCT ride_id) AS unique_ids,
 SUM(ride_date IS NULL OR city IS NULL OR ride_status IS NULL) AS missing_critical,
 SUM(ride_status <> 'Completed' AND fare_inr <> 0) AS invalid_cancelled_fares
FROM rides;

-- 02 | KPI overview (fare value is NOT platform revenue)
SELECT COUNT(*) bookings,
 SUM(ride_status='Completed') completed_rides,
 ROUND(100*AVG(ride_status='Completed'),2) completion_pct,
 ROUND(SUM(CASE WHEN ride_status='Completed' THEN fare_inr ELSE 0 END),2) completed_fare_value_inr,
 ROUND(AVG(CASE WHEN ride_status='Completed' THEN fare_inr END),2) avg_completed_fare_inr
FROM rides;

-- 03 | Monthly trends
SELECT DATE_FORMAT(ride_date,'%Y-%m') month,
 COUNT(*) bookings,SUM(ride_status='Completed') completed,
 ROUND(100*AVG(ride_status='Completed'),2) completion_pct,
 ROUND(SUM(fare_inr),2) fare_value_inr
FROM rides GROUP BY DATE_FORMAT(ride_date,'%Y-%m') ORDER BY month;

-- 04 | City performance
SELECT city,COUNT(*) bookings,SUM(ride_status='Completed') completed,
 ROUND(100*AVG(ride_status='Completed'),2) completion_pct,
 ROUND(SUM(fare_inr),2) fare_value_inr
FROM rides GROUP BY city ORDER BY bookings DESC;

-- 05 | Ride-type performance
SELECT ride_type,COUNT(*) bookings,
 ROUND(AVG(CASE WHEN ride_status='Completed' THEN fare_inr END),2) avg_fare,
 ROUND(100*AVG(ride_status='Completed'),2) completion_pct
FROM rides GROUP BY ride_type ORDER BY bookings DESC;

-- 06 | Peak booking hours
SELECT booking_hour,COUNT(*) bookings FROM rides GROUP BY booking_hour ORDER BY bookings DESC;

-- 07 | Cancellation drivers by city and type
SELECT city,ride_type,COUNT(*) bookings,
 SUM(ride_status<>'Completed') cancellations,
 ROUND(100*AVG(ride_status<>'Completed'),2) cancellation_pct
FROM rides GROUP BY city,ride_type HAVING COUNT(*)>=30 ORDER BY cancellation_pct DESC;

-- 08 | Repeat customers
WITH customer_bookings AS (SELECT customer_id,COUNT(*) n FROM rides GROUP BY customer_id)
SELECT COUNT(*) customers, SUM(n>1) repeat_customers,
 ROUND(100*AVG(n>1),2) repeat_customer_pct FROM customer_bookings;

-- 09 | Year over year monthly comparison
WITH m AS (SELECT YEAR(ride_date) yr,MONTH(ride_date) mo,COUNT(*) bookings FROM rides GROUP BY 1,2)
SELECT a.mo,a.bookings bookings_2025,b.bookings bookings_2026,
 ROUND(100*(b.bookings-a.bookings)/NULLIF(a.bookings,0),2) yoy_pct
FROM m a JOIN m b ON a.mo=b.mo AND a.yr=2025 AND b.yr=2026 ORDER BY a.mo;
