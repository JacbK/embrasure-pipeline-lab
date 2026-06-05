select
  pickup_date,
  pickup_borough,
  dropoff_borough,
  count(*) as trip_count,
  sum(case when is_high_fare_outlier then 1 else 0 end) as high_fare_outlier_count,
  sum(case when is_speed_outlier then 1 else 0 end) as speed_outlier_count,
  avg(dollars_per_mile) as avg_dollars_per_mile,
  percentile_approx(dollars_per_mile, 0.95) as p95_dollars_per_mile,
  {{ safe_divide('sum(case when is_high_fare_outlier then 1 else 0 end)', 'count(*)') }} as high_fare_outlier_rate,
  {{ safe_divide('sum(case when is_speed_outlier then 1 else 0 end)', 'count(*)') }} as speed_outlier_rate
from {{ ref('int_fare_anomaly_features') }}
group by 1, 2, 3
having count(*) >= {{ var('anomaly_min_trip_count', 25) }}
