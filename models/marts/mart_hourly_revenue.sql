select
  pickup_hour,
  pickup_borough,
  payment_type_name,
  sum(trip_count) as trip_count,
  sum(passenger_count) as passenger_count,
  sum(fare_amount) as fare_amount,
  sum(tip_amount) as tip_amount,
  sum(total_amount) as total_revenue,
  {{ safe_divide('sum(tip_amount)', 'nullif(sum(fare_amount), 0)') }} as tip_to_fare_ratio,
  {{ safe_divide('sum(total_amount)', 'nullif(sum(trip_distance_miles), 0)') }} as revenue_per_mile,
  avg(avg_trip_duration_minutes) as avg_trip_duration_minutes
from {{ ref('int_hourly_zone_demand') }}
group by 1, 2, 3
