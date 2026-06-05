select
  cast(LocationID as int) as location_id,
  trim(cast(Borough as string)) as borough,
  trim(cast(Zone as string)) as zone_name,
  trim(cast(service_zone as string)) as service_zone
from {{ source('tlc_raw', 'taxi_zones') }}
where LocationID is not null
