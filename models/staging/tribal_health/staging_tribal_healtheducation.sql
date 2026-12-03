{{ config(materialized='table') }}

with source_data as (
    select * 
    from {{ source('tribal_health', 'tabVillage_Health_Education') }}
    where date is not null
      and (docstatus < 2 or docstatus is null)
),

deduped as (
    select
        *,
        row_number() over (
            partition by name
            order by modified desc
        ) as rn
    from source_data
),

cleaned as (
    select
        name as session_id,
        
        -- Date field
        {{ validate_date('date') }} as date,
        
        -- Village & Area
        nullif(trim(village), '') as village,
        nullif(trim(area), '')    as area,
        
        -- Session status
        trim(session_conducted)          as session_conducted,
        trim(reason_for_not_conducting)  as reason_for_not_conducting_session,
        
        -- Counts
        cast(number_of_places as integer)             as number_of_places,
        cast(total_number_of_participants as integer) as total_number_of_participants,
        
        -- Staff & Logistics
        nullif(trim(health_educator_name), '') as health_educator_name,
        nullif(trim(search_driver_name), '')   as search_driver_name,
        
        -- Village Patil engagement
        trim(village_patil_met)                  as village_patil_met,
        nullif(trim(village_patil_name), '')     as village_patil_name,
        nullif(trim(village_patil_feedback), '') as village_patil_feedback,
        nullif(trim(reason_for_not_meeting_patil), '') as reason_for_not_meeting_patil,
        
        -- Source audit
        nullif(trim(raw_village_health_education), '') as raw_village_health_education,
        modified as _modified_at

    from deduped
    where rn = 1
)

select * from cleaned