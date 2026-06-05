select *
from {{ ref('stg_yellow_trips') }}
where is_valid_trip
  and (
    trip_duration_minutes <= 0
    or trip_duration_minutes > 360
  )
