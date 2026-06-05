select
  pickup_date,
  pickup_borough,
  payment_type_name,
  trip_count,
  tipped_trip_count,
  avg_tip_amount,
  median_tip_amount,
  avg_tip_to_fare_ratio,
  tip_incidence_rate,
  case
    when payment_type_name = 'credit_card' and tip_incidence_rate < 0.55 then 'low_card_tip_incidence'
    when avg_tip_to_fare_ratio > 0.35 then 'high_tip_ratio'
    else 'normal'
  end as tip_behavior_flag
from {{ ref('int_tip_behavior') }}
