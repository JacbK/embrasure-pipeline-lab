with base as (
  select
    *,
    avg(dollars_per_mile) over (partition by pickup_borough, dropoff_borough) as corridor_avg_dollars_per_mile,
    stddev_samp(dollars_per_mile) over (partition by pickup_borough, dropoff_borough) as corridor_stddev_dollars_per_mile,
    avg(trip_duration_minutes) over (partition by pickup_borough, dropoff_borough) as corridor_avg_duration_minutes
  from {{ ref('int_trip_enriched') }}
)

select
  *,
  case
    when dollars_per_mile is null then false
    when corridor_stddev_dollars_per_mile is null or corridor_stddev_dollars_per_mile = 0 then false
    when dollars_per_mile > corridor_avg_dollars_per_mile + 3 * corridor_stddev_dollars_per_mile then true
    else false
  end as is_high_fare_outlier,
  case
    when mph_estimate is null then false
    when mph_estimate > 85 or mph_estimate < 1 then true
    else false
  end as is_speed_outlier
from base
