select
  zone_pair,
  pickup_location_id,
  dropoff_location_id,
  pickup_borough,
  dropoff_borough,
  pickup_zone,
  dropoff_zone,
  count(*) as trip_count,
  sum(total_amount) as total_revenue,
  avg(trip_distance_miles) as avg_distance_miles,
  avg(trip_duration_minutes) as avg_duration_minutes,
  avg(dollars_per_mile) as avg_dollars_per_mile,
  sum(case when touches_airport then 1 else 0 end) as airport_trip_count
from {{ ref('int_trip_enriched') }}
group by 1, 2, 3, 4, 5, 6, 7
