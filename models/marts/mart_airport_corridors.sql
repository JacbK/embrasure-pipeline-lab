select
  zone_pair,
  pickup_location_id,
  dropoff_location_id,
  pickup_borough,
  dropoff_borough,
  pickup_zone,
  dropoff_zone,
  trip_count,
  total_revenue,
  avg_distance_miles,
  avg_duration_minutes,
  avg_dollars_per_mile,
  airport_trip_count,
  {{ safe_divide('airport_trip_count', 'nullif(trip_count, 0)') }} as airport_trip_share
from {{ ref('int_zone_pair_corridors') }}
where pickup_location_id in (132, 138)
   or dropoff_location_id in (132, 138)
