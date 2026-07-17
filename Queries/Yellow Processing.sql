CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.NYC_Taxi.yellow-journey` AS 
SELECT 
  t1.pickup_year, 
  t1.pickup_month, 
  FORMAT_TIMESTAMP('%b', t1.pickup_datetime) as pickup_month_name, 
  EXTRACT(DAY FROM t1.pickup_datetime) AS pickup_day, 
  FORMAT_TIMESTAMP('%a', t1.pickup_datetime) as pickup_day_name, 
  t1.pickup_hour, 
  COUNT(t1.ride_id) AS total_trips, 
  SUM(t2.total_amount) AS total_revenue,
  SUM(t2.total_amount) / COUNT(t1.ride_id) AS average_revenue_per_trip, 
  SUM(t2.tip_amount) / NULLIF(SUM(t2.fare_amount), 0) AS average_tip_percentage,
  SUM(t1.trip_distance) as trip_distance,
  SUM(t1.passenger_count) AS total_passengers,
  FROM `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_journey` AS t1 
  JOIN `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id 
  GROUP BY 
  t1.pickup_year, 
  t1.pickup_month, 
  pickup_month_name, 
  t1.pickup_hour, 
  pickup_day, 
  pickup_day_name 
  ORDER BY 
 t1.pickup_year, 
 t1.pickup_month, 
 pickup_day, 
 t1.pickup_hour;

CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.NYC_Taxi.yellow-payment` AS 
SELECT 
  -- Time Dimensions
  t1.pickup_year, 
  t1.pickup_month, 
  FORMAT_TIMESTAMP('%b', t1.pickup_datetime) AS pickup_month_name, 
  EXTRACT(DAY FROM t1.pickup_datetime) AS pickup_day, 
  FORMAT_TIMESTAMP('%a', t1.pickup_datetime) AS pickup_day_name, 
  t1.pickup_hour, 
  -- Volume Metrics
  COUNT(t1.ride_id) AS total_trips, 
  SUM(t1.passenger_count) AS total_passengers,

  -- Financial Metrics (The "Everything" Part)
  SUM(t2.fare_amount) AS total_fare,
  SUM(t2.tip_amount) AS total_tips,
  SUM(t2.tolls_amount) AS total_tolls,
  SUM(t2.mta_tax) AS total_mta_tax,
  SUM(t2.extra) AS total_extra_charges,
  SUM(t2.imp_surcharge) AS total_improvement_surcharge,
  SUM(t2.total_amount) AS total_revenue,

  -- Performance & Averages
  AVG(t2.total_amount) AS avg_total_amount,
  t1.trip_distance,
  -- Average Tip % based on fare (avoiding division by zero)
  SAFE_DIVIDE(SUM(t2.tip_amount), SUM(t2.fare_amount)) AS avg_tip_rate,
  -- Average Fare per Mile
  SAFE_DIVIDE(SUM(t2.fare_amount), SUM(t1.trip_distance)) AS fare_per_mile,
  t2.payment_method,
  
FROM `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_journey` AS t1 
JOIN `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id 
GROUP BY 
  t1.pickup_year, 
  t1.pickup_month, 
  pickup_month_name, 
  pickup_day, 
  pickup_day_name,
  t1.pickup_hour,
  t2.payment_method

ORDER BY 
  t1.pickup_year DESC, 
  t1.pickup_month DESC, 
  pickup_day DESC, 
  t1.pickup_hour DESC;


CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.NYC_Taxi.yellow-geospatial` AS 
SELECT 
  t1.pickup_year, 
  t1.pickup_month, 
  EXTRACT(DAY FROM t1.pickup_datetime) AS pickup_day,             

  t1.pickup_location_id AS pickup_id,
  t1.dropoff_location_id AS dropoff_id,

  COUNT(*) AS total_trips, 
  SUM(t1.passenger_count) AS total_passengers,
  SUM(t2.total_amount) AS total_revenue,
  SAFE_DIVIDE(SUM(t2.tip_amount), NULLIF(SUM(t2.fare_amount), 0)) AS avg_tip_rate,
  -- Average Fare per Mile
  SAFE_DIVIDE(SUM(t2.fare_amount), SUM(t1.trip_distance)) AS fare_per_mile,
  SUM(t1.trip_distance) as trip_distance,
  SUM(t2.tip_amount) AS total_tips,

FROM `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_journey` AS t1 
INNER JOIN `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_payment` AS t2 
  ON t1.ride_id = t2.ride_id
GROUP BY 1, 2, 3, 4, 5



                                          