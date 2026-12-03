{{ config(materialized='table') }}

with source_data as (
    select *
    from {{ source('tribal_health', 'tabVillage_Health_Education_Topic') }}
    where parent is not null
      and trim(parent) <> ''
      and topic is not null
      and trim(topic) <> ''
),

cleaned as (
    select
        name as topic_row_id,
        trim(parent) as session_id,
        cast(idx as integer) as topic_sequence,
        trim(topic) as topic
    from source_data
)

select * from cleaned
