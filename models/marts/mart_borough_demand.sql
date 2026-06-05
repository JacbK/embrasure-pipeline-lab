with hourly as (
  select
    pickup_hour,
    pickup_borough,
    sum(trip_count) as trip_count,
    sum(total_revenue) as total_revenue
  from {{ ref('mart_hourly_revenue') }}
  group by 1, 2
),

windowed as (
  select
    *,
    avg(trip_count) over (
      partition by pickup_borough
      order by pickup_hour
      rows between 23 preceding and current row
    ) as rolling_24h_trip_count,
    avg(total_revenue) over (
      partition by pickup_borough
      order by pickup_hour
      rows between 23 preceding and current row
    ) as rolling_24h_revenue
  from hourly
)

select
  pickup_hour,
  pickup_borough,
  trip_count,
  total_revenue,
  rolling_24h_trip_count,
  rolling_24h_revenue,
  trip_count - rolling_24h_trip_count as demand_delta_vs_rolling_24h,
  {{ safe_divide('trip_count - rolling_24h_trip_count', 'nullif(rolling_24h_trip_count, 0)') }} as demand_delta_pct_vs_rolling_24h
from windowed
