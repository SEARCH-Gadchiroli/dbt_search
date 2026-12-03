{{ config(materialized='table') }}

-- ─────────────────────────────────────────────────────────────────────────────
-- One row per topic per session.
-- Use this model in Metabase to filter by "topic" as a plain text field.
-- 
-- Row count = sessions × topics covered per session
--   e.g. a session covering 3 topics → 3 rows, all other columns identical.
-- ─────────────────────────────────────────────────────────────────────────────

with base as (
    select * from {{ ref('prod_tribal_healtheducation') }}
),

topics as (
    select * from {{ ref('staging_tribal_healtheducation_topics') }}
),

topics_joined as (
    select
        b.session_id,
        b.date,
        b.area,
        b.village,
        b.villages,
        b.villages_in_karwafa_area,
        b.villages_in_pendhari_area,
        b.villages_in_dhanora_area,
        b.villages_in_rangi_area,
        b.villages_in_murumgao_area,
        b.session_conducted,
        b.reason_for_not_conducting_session,
        b.number_of_locations,
        b.location_1_name,
        b.location_1_participants,
        b.location_2_name,
        b.location_2_participants,
        b.location_3_name,
        b.location_3_participants,
        b.location_4_name,
        b.location_4_participants,
        b.total_number_of_participants,
        b.health_educator_name,
        b.search_driver_name,
        b.village_patil_met,
        b.village_patil_name,
        b.village_patil_feedback,
        b.reason_for_not_meeting_patil,
        b.raw_village_health_education,
        t.topic as topic_raw,
        case
            when t.topic ilike '%Mosquito Net%' or t.topic ilike '%मच्छरदाणी%' then 'मच्‍छरदाणीचा वापर'
            when t.topic ilike '%Heat Stroke%' or t.topic ilike '%उष्माघात%' then 'उष्माघात'
            when t.topic ilike '%Scabies%' or t.topic ilike '%खरू%' then 'खरूज'
            when t.topic ilike '%Ringworm%' or t.topic ilike '%गजकर्ण%' then 'गजकर्ण'
            when t.topic ilike '%Jaipur Foot%' or t.topic ilike '%जयपुर फुट%' then 'जयपुर फुट कॅम्प'
            when t.topic ilike '%Diarrhea%' or t.topic ilike '%डायरिया%' then 'डायरिया'
            when t.topic ilike '%Back Pain%' or t.topic ilike '%LUMBAGO%' or t.topic ilike '%पाठ कंबरदुखी%' then 'पाठ कंबरदुखी'
            when t.topic ilike '%Water Purification%' or t.topic ilike '%पाण्याचे शुद्धीकरण%' then 'पाण्याचे शुद्धीकरण'
            when t.topic ilike '%BP%' or t.topic ilike '%बीपी%' then 'बीपी'
            when t.topic ilike '%Paralysis%' or t.topic ilike '%लकवा%' then 'लकवा'
            else t.topic
        end as topic
    from base b
    inner join topics t
        on b.session_id = t.session_id
)

select * from topics_joined
order by date desc, topic