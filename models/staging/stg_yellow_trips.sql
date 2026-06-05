with raw as (
  select * from {{ source('tlc_raw', 'yellow_trips') }}
),

typed as (
  select
    cast(VendorID as int) as vendor_id,
    cast(tpep_pickup_datetime as timestamp) as pickup_at,
    cast(tpep_dropoff_datetime as timestamp) as dropoff_at,
    cast(passenger_count as double) as passenger_count,
    cast(trip_distance as double) as trip_distance_miles,
    cast(RatecodeID as int) as rate_code_id,
    cast(PULocationID as int) as pickup_location_id,
    cast(DOLocationID as int) as dropoff_location_id,
    cast(payment_type as int) as payment_type,
    cast(fare_amount as double) as fare_amount,
    cast(extra as double) as extra_amount,
    cast(mta_tax as double) as mta_tax,
    cast(tip_amount as double) as tip_amount,
    cast(tolls_amount as double) as tolls_amount,
    cast(improvement_surcharge as double) as improvement_surcharge,
    cast(total_amount as double) as total_amount,
    cast(congestion_surcharge as double) as congestion_surcharge,
    cast(Airport_fee as double) as airport_fee
  from raw
),

enriched as (
  select
    *,
    timestampdiff(MINUTE, pickup_at, dropoff_at) as trip_duration_minutes,
    date_trunc('HOUR', pickup_at) as pickup_hour,
    to_date(pickup_at) as pickup_date,
    case payment_type
      when 1 then 'credit_card'
      when 2 then 'cash'
      when 3 then 'no_charge'
      when 4 then 'dispute'
      when 5 then 'unknown'
      when 6 then 'voided_trip'
      else 'other'
    end as payment_type_name,
    case
      when pickup_at is null or dropoff_at is null then false
      when timestampdiff(MINUTE, pickup_at, dropoff_at) <= 0 then false
      when timestampdiff(MINUTE, pickup_at, dropoff_at) > 360 then false
      when trip_distance_miles <= 0 or trip_distance_miles > 150 then false
      when fare_amount < 0 or total_amount < 0 then false
      when pickup_location_id is null or dropoff_location_id is null then false
      else true
    end as is_valid_trip,
    case when pickup_location_id in (132, 138) or dropoff_location_id in (132, 138) then true else false end as touches_airport
  from typed
)

select * from enriched
