select
  pickup_date,
  pickup_borough,
  payment_type_name,
  count(*) as trip_count,
  sum(case when tip_amount > 0 then 1 else 0 end) as tipped_trip_count,
  avg(tip_amount) as avg_tip_amount,
  percentile_approx(tip_amount, 0.5) as median_tip_amount,
  avg(tip_to_fare_ratio) as avg_tip_to_fare_ratio,
  {{ safe_divide('sum(case when tip_amount > 0 then 1 else 0 end)', 'count(*)') }} as tip_incidence_rate
from {{ ref('int_trip_enriched') }}
group by 1, 2, 3
