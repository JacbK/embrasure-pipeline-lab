select
  pickup_hour,
  pickup_borough,
  pickup_zone,
  payment_type_name,
  count(*) as trip_count,
  sum(passenger_count) as passenger_count,
  sum(trip_distance_miles) as trip_distance_miles,
  sum(fare_amount) as fare_amount,
  sum(tip_amount) as tip_amount,
  sum(total_amount) as total_amount,
  avg(trip_duration_minutes) as avg_trip_duration_minutes,
  avg(dollars_per_mile) as avg_dollars_per_mile
from {{ ref('int_trip_enriched') }}
group by 1, 2, 3, 4
