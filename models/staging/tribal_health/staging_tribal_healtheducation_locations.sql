{{ config(materialized='table') }}

with source_data as (
    select *
    from {{ source('tribal_health', 'tabVillage_Health_Education_Location') }}
    where parent is not null
      and trim(parent) <> ''
      and location_name is not null
      and trim(location_name) <> ''
),

cleaned as (
    select
        name as location_row_id,
        trim(parent) as session_id,
        cast(idx as integer) as location_sequence,
        trim(location_name) as location_name,
        cast(number_of_participants as integer) as participants
    from source_data
)

select * from cleaned
