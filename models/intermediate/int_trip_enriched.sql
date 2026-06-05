with trips as (
  select * from {{ ref('stg_yellow_trips') }}
  where is_valid_trip
),

pickup_zones as (
  select * from {{ ref('stg_taxi_zones') }}
),

dropoff_zones as (
  select * from {{ ref('stg_taxi_zones') }}
)

select
  trips.*,
  pickup_zones.borough as pickup_borough,
  pickup_zones.zone_name as pickup_zone,
  pickup_zones.service_zone as pickup_service_zone,
  dropoff_zones.borough as dropoff_borough,
  dropoff_zones.zone_name as dropoff_zone,
  dropoff_zones.service_zone as dropoff_service_zone,
  concat(coalesce(pickup_zones.borough, 'Unknown'), ' -> ', coalesce(dropoff_zones.borough, 'Unknown')) as borough_flow,
  concat(cast(pickup_location_id as string), ' -> ', cast(dropoff_location_id as string)) as zone_pair,
  {{ safe_divide('tip_amount', 'nullif(fare_amount, 0)') }} as tip_to_fare_ratio,
  {{ safe_divide('total_amount', 'nullif(trip_distance_miles, 0)') }} as dollars_per_mile,
  {{ safe_divide('trip_distance_miles', 'nullif(trip_duration_minutes, 0)') }} * 60 as mph_estimate
from trips
left join pickup_zones on trips.pickup_location_id = pickup_zones.location_id
left join dropoff_zones on trips.dropoff_location_id = dropoff_zones.location_id
