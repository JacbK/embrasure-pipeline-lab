select
  to_date(pickup_hour) as service_date,
  sum(trip_count) as trip_count,
  sum(passenger_count) as passenger_count,
  sum(total_revenue) as total_revenue,
  sum(tip_amount) as tip_amount,
  {{ safe_divide('sum(total_revenue)', 'nullif(sum(trip_count), 0)') }} as revenue_per_trip,
  {{ safe_divide('sum(tip_amount)', 'nullif(sum(fare_amount), 0)') }} as tip_to_fare_ratio,
  avg(avg_trip_duration_minutes) as avg_trip_duration_minutes
from {{ ref('mart_hourly_revenue') }}
group by 1
