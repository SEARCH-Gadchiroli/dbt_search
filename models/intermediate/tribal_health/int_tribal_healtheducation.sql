{{ config(materialized='table') }}

with base as (
    select * from {{ ref('staging_tribal_healtheducation') }}
),

locations as (
    select * from {{ ref('staging_tribal_healtheducation_locations') }}
),

topics_agg as (
    select
        session_id,
        string_agg(topic, ', ' order by topic_sequence) as health_education_topics
    from {{ ref('staging_tribal_healtheducation_topics') }}
    group by session_id
),

joined as (
    select
        b.session_id,
        b.date,
        t.health_education_topics,
        b.area,
        b.area as area_name,
        b.village as village_name,
        b.session_conducted,
        b.reason_for_not_conducting_session,
        b.number_of_places as number_of_locations,
        l.location_sequence,
        l.location_name,
        l.participants,
        b.total_number_of_participants,
        b.health_educator_name,
        b.search_driver_name,
        b.village_patil_met,
        b.village_patil_name,
        b.village_patil_feedback,
        b.reason_for_not_meeting_patil,
        b.raw_village_health_education
    from base b
    left join topics_agg t
        on b.session_id = t.session_id
    left join locations l
        on b.session_id = l.session_id
)

select * from joined
order by date desc, session_id, location_sequence