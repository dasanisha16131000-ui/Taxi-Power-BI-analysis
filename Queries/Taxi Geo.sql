-- ============================================================================
-- 1. RAW GEOSPATIAL VIEW
-- ============================================================================
-- References the public NYC taxi zone geographic boundaries directly.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.nyc.taxi_geo_raw` AS 
SELECT * 
FROM `bigquery-public-data.new_york_taxi_trips.taxi_zone_geom`;

-- ============================================================================
-- 2. PROCESSED GEOSPATIAL VIEW (Extracting Lat/Lon from Centroids)
-- ============================================================================
-- Calculates the center point (centroid) latitude and longitude for each zone 
-- and deduplicates zone IDs, keeping only one record per zone.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.taxi_geo_processed` AS 
SELECT 
  zone_id,
  zone_name,
  borough,
  -- Extract latitude (Y) and longitude (X) from the geographic center of the zone
  ST_Y(ST_CENTROID(zone_geom)) AS latitude,
  ST_X(ST_CENTROID(zone_geom)) AS longitude 
FROM `nyc-taxi-analysis-490509.nyc.taxi_geo_raw`
-- Deduplicate by zone_id, ensuring unique entries for downstream joins
QUALIFY ROW_NUMBER() OVER(PARTITION BY CAST(zone_id AS INT64) ORDER BY latitude DESC) = 1;

-- ============================================================================
-- 3. YELLOW TAXI GEOSPATIAL JOIN VIEW
-- ============================================================================
-- Enriches Yellow Taxi trip records with human-readable zone names, boroughs,
-- and geographical coordinates for both pickup and dropoff locations.
CREATE OR REPLACE VIEW `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_geo_processed` AS 
SELECT 
  ny.ride_id,
  ny.pickup_date,
  ny.pickup_year,
  ny.pickup_month,
  ny.pickup_hour,
  ny.dropoff_date,
  ny.dropoff_year,
  ny.dropoff_month,
  ny.dropoff_hour,
  ny.pickup_location_id,
  ny.dropoff_location_id,
  -- Pickup Location details
  ng_pic.zone_name AS pickup_zone_name,
  ng_pic.borough AS pickup_borough,
  ng_pic.latitude AS pickup_lat,
  ng_pic.longitude AS pickup_lon,
  -- Dropoff Location details
  ng_dro.zone_name AS dropoff_zone_name,
  ng_dro.borough AS dropoff_borough,
  ng_dro.latitude AS dropoff_lat,
  ng_dro.longitude AS dropoff_lon
FROM `nyc-taxi-analysis-490509.taxi_processed.yellow_taxi_processed` AS ny
-- Join to get coordinates and names for the pickup location
LEFT JOIN `nyc-taxi-analysis-490509.taxi_processed.taxi_geo_processed` AS ng_pic
  ON CAST(ny.pickup_location_id AS STRING) = ng_pic.zone_id
-- Join to get coordinates and names for the dropoff location
LEFT JOIN `nyc-taxi-analysis-490509.taxi_processed.taxi_geo_processed` AS ng_dro
  ON CAST(ny.dropoff_location_id AS STRING) = ng_dro.zone_id;