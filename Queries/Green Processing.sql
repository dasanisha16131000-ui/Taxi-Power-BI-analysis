/*******************************************************************************
  GREEN TAXI BI PROCESSING LAYER
  Project: NYC Taxi Analysis
  Author: Anish Kumar
  Description: This script creates three optimized views for BI Dashboards.
*******************************************************************************/

-- 1. TIME-SERIES VIEW (For Trend Analysis)
-- Purpose: Optimized for line charts and bar graphs showing volume/revenue by hour.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.Yellow_BI_processing.green-journey` AS 
SELECT 
  t1.pickup_year, 
  t1.pickup_month, 
  FORMAT_TIMESTAMP('%b', t1.pickup_datetime) as pickup_month_name, 
  EXTRACT(DAY FROM t1.pickup_datetime) AS pickup_day, 
  FORMAT_TIMESTAMP('%a', t1.pickup_datetime) as pickup_day_name, 
  t1.pickup_hour, 
  
  -- Volume & Revenue Totals
  COUNT(t1.ride_id) AS total_trips, 
  SUM(t2.total_amount) AS total_revenue,
  
  -- Averages & Efficiency
  SUM(t2.total_amount) / COUNT(t1.ride_id) AS average_revenue_per_trip, 
  SUM(t2.tip_amount) / NULLIF(SUM(t2.fare_amount), 0) AS average_tip_percentage 

FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_journey` AS t1 
JOIN `nyc-taxi-analysis-490509.taxi_processed.green_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id 
GROUP BY 1, 2, 3, 4, 5, 6
ORDER BY 1, 2, 4, 6;


-- 2. FINANCIAL DETAIL VIEW (For Accounting/Revenue Analysis)

-- Purpose: Provides a full breakdown of where money goes (taxes, tolls, fees).
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.Yellow_BI_processing.green-payment` AS 
SELECT 
  t1.pickup_year, 
  t1.pickup_month, 
  FORMAT_TIMESTAMP('%b', t1.pickup_datetime) AS pickup_month_name, 
  EXTRACT(DAY FROM t1.pickup_datetime) AS pickup_day, 
  FORMAT_TIMESTAMP('%a', t1.pickup_datetime) AS pickup_day_name, 
  t1.pickup_hour, 

  -- Passenger & Trip Counts
  COUNT(t1.ride_id) AS total_trips, 
  SUM(t1.passenger_count) AS total_passengers,

  -- Revenue Component Breakdown
  SUM(t2.fare_amount) AS total_fare,
  SUM(t2.tip_amount) AS total_tips,
  SUM(t2.tolls_amount) AS total_tolls,
  SUM(t2.mta_tax) AS total_mta_tax,
  SUM(t2.extra) AS total_extra_charges,
  SUM(t2.imp_surcharge) AS total_improvement_surcharge,
  SUM(t2.total_amount) AS total_revenue,

  -- Key Performance Indicators (KPIs)
  AVG(t2.total_amount) AS avg_total_amount,
  AVG(t1.trip_distance) AS avg_trip_distance,
  SAFE_DIVIDE(SUM(t2.tip_amount), SUM(t2.fare_amount)) AS avg_tip_rate,
  SAFE_DIVIDE(SUM(t2.fare_amount), SUM(t1.trip_distance)) AS fare_per_mile

FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_journey` AS t1 
JOIN `nyc-taxi-analysis-490509.taxi_processed.green_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id 
GROUP BY 1, 2, 3, 4, 5, 6
ORDER BY 1 DESC, 2 DESC, 4 DESC, 6 DESC;


-- 3. GEOSPATIAL VIEW (For Maps & Route Analysis)
-- Purpose: Aggregated by Month and Location ID to keep the dashboard fast.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.Yellow_BI_processing.green-geospatial` AS 
SELECT 
  t1.pickup_year, 
  t1.pickup_month, 
  FORMAT_TIMESTAMP('%b', t1.pickup_datetime) as pickup_month_name, 
  
  -- Location Dimensions
  t1.pickup_location_id AS pickup_id,
  t1.dropoff_location_id AS dropoff_id,

  -- Geospatial Metrics
  COUNT(*) AS total_trips, 
  SUM(t1.passenger_count) AS total_passengers,
  SUM(t2.total_amount) AS total_revenue,
  SAFE_DIVIDE(SUM(t2.tip_amount), NULLIF(SUM(t2.fare_amount), 0)) AS avg_tip_rate

FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_journey` AS t1 
INNER JOIN `nyc-taxi-analysis-490509.taxi_processed.green_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id
GROUP BY 1, 2, 3, 4, 5;