-- ============================================================================
-- 1. RAW VIEW (Combining 2020-2022 Green Taxi Data)
-- ============================================================================
-- Consolidates three years of raw Green Taxi trip data into a single view.
-- Also generates a unique hash key for each trip and extracts time components.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.nyc.green_taxi_raw` AS
SELECT
  vendor_id,
  -- Generate a unique record identifier by hashing key trip variables
  TO_HEX(SHA256(CONCAT(
    CAST(vendor_id AS STRING), 
    CAST(pickup_datetime AS STRING), 
    CAST(dropoff_datetime AS STRING),
    CAST(pickup_location_id AS STRING),
    CAST(dropoff_location_id AS STRING),
    CAST(trip_distance AS STRING),
    CAST(fare_amount AS STRING),
    CAST(total_amount AS STRING)
  ))) AS ride_id,
  pickup_datetime,
  DATE(pickup_datetime) AS pickup_date,
  EXTRACT(YEAR FROM pickup_datetime) AS pickup_year,
  EXTRACT(MONTH FROM pickup_datetime) AS pickup_month,
  EXTRACT(HOUR FROM pickup_datetime) AS pickup_hour,
  dropoff_datetime,
  DATE(dropoff_datetime) AS dropoff_date,
  EXTRACT(YEAR FROM dropoff_datetime) AS dropoff_year,
  EXTRACT(MONTH FROM dropoff_datetime) AS dropoff_month,
  EXTRACT(HOUR FROM dropoff_datetime) AS dropoff_hour,
  passenger_count,
  trip_distance,
  rate_code,
  store_and_fwd_flag,
  payment_type,
  fare_amount,
  extra,
  mta_tax,
  tip_amount,
  tolls_amount,
  imp_surcharge,
  airport_fee,
  total_amount,
  pickup_location_id,
  dropoff_location_id,
  data_file_year,
  data_file_month
FROM (
  -- Combine annual source datasets using UNION ALL
  SELECT * FROM `bigquery-public-data.new_york_taxi_trips.tlc_green_trips_2020`
  UNION ALL
  SELECT * FROM `bigquery-public-data.new_york_taxi_trips.tlc_green_trips_2021`
  UNION ALL
  SELECT * FROM `bigquery-public-data.new_york_taxi_trips.tlc_green_trips_2022`
);

-- ============================================================================
-- 2. PROCESSED VIEW (Data Cleaning)
-- ============================================================================
-- Filters out invalid, incomplete, or corrupted taxi trip records.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.green_taxi_processed` AS
SELECT * 
FROM `nyc-taxi-analysis-490509.nyc.green_taxi_raw`
WHERE pickup_year IN (2020, 2021, 2022) -- Restrict data to the desired target years
  AND passenger_count > 0               -- Eliminate trips with zero passengers
  AND trip_distance > 0                 -- Eliminate trips with no distance recorded
  AND fare_amount > 0                   -- Ensure a positive base fare
  AND total_amount > 0                  -- Ensure a positive total charge
  AND vendor_id IN ('1', '2')            -- Keep only authorized vendors
  AND rate_code IN ('1.0', '2.0', '3.0', '4.0', '5.0', '6.0') -- Restrict to valid rate codes
  AND store_and_fwd_flag IN ('N', 'Y');  -- Validate store-and-forward flag status

-- ============================================================================
-- 3. PAYMENT VIEW
-- ============================================================================
-- Decodes payment type numeric IDs into human-readable descriptions for reporting.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.green_taxi_payment` AS
SELECT
  vendor_id, 
  ride_id, 
  passenger_count, 
  trip_distance, 
  rate_code, 
  payment_type,
  fare_amount, 
  extra, 
  mta_tax, 
  tip_amount, 
  tolls_amount, 
  imp_surcharge, 
  airport_fee, 
  total_amount,
  -- Map the numeric payment_type code to its official TLC description
  CASE 
    WHEN payment_type = '1' THEN 'CREDIT CARD'
    WHEN payment_type = '2' THEN 'CASH'
    WHEN payment_type = '3' THEN 'NO CHARGE'
    WHEN payment_type = '4' THEN 'DISPUTE'
    ELSE 'Unknown'
  END AS payment_method
FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_processed`;

-- ============================================================================
-- 4. JOURNEY VIEW
-- ============================================================================
-- Isolates space/time tracking variables and computes active transit duration.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.green_taxi_journey` AS
SELECT
  vendor_id, 
  ride_id, 
  pickup_datetime, 
  pickup_date, 
  pickup_year, 
  pickup_month, 
  pickup_hour,
  dropoff_datetime, 
  dropoff_date, 
  dropoff_year, 
  dropoff_month, 
  dropoff_hour,
  passenger_count, 
  trip_distance,
  -- Calculate elapsed trip time in minutes using timestamp difference
  TIMESTAMP_DIFF(dropoff_datetime, pickup_datetime, MINUTE) AS trip_duration
FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_processed`;

-- ============================================================================
-- 5. GEOSPATIAL VIEW
-- ============================================================================
-- Joins trip data with spatial zone coordinates to map pickup and dropoff locations.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.green_taxi_geospatial` AS 
WITH unique_geo AS (
  -- Deduplicate geospatial zone records, keeping one unique location ID entry
  SELECT 
    zone_id, 
    zone_name, 
    borough, 
    latitude, 
    longitude
  FROM `nyc-taxi-analysis-490509.nyc.taxi_geo_processed`
  QUALIFY ROW_NUMBER() OVER(PARTITION BY CAST(zone_id AS INT64) ORDER BY latitude DESC) = 1
)
SELECT 
  ny.ride_id,
  ny.pickup_location_id,
  ny.dropoff_location_id,
  -- Pickup Location geospatial details
  p_geo.zone_name AS pickup_zone_name, 
  p_geo.borough AS pickup_borough, 
  p_geo.latitude AS pickup_lat, 
  p_geo.longitude AS pickup_lon,
  -- Dropoff Location geospatial details
  d_geo.zone_name AS dropoff_zone_name, 
  d_geo.borough AS dropoff_borough, 
  d_geo.latitude AS dropoff_lat, 
  d_geo.longitude AS dropoff_lon
FROM `nyc-taxi-analysis-490509.taxi_processed.green_taxi_processed` AS ny
-- Join on Pickup Coordinates
LEFT JOIN unique_geo AS p_geo 
  ON CAST(ny.pickup_location_id AS INT64) = CAST(p_geo.zone_id AS INT64)
-- Join on Dropoff Coordinates
LEFT JOIN unique_geo AS d_geo 
  ON CAST(ny.dropoff_location_id AS INT64) = CAST(d_geo.zone_id AS INT64);