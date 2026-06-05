select *
from {{ ref('int_trip_enriched') }}
where pickup_borough is null
   or dropoff_borough is null
