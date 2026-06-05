select *
from {{ ref('stg_yellow_trips') }}
where is_valid_trip
  and (
    fare_amount < 0
    or total_amount < 0
    or total_amount > 2500
  )
