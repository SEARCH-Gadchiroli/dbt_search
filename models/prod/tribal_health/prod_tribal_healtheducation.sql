{{ config(materialized='table') }}

with staged as (
    select * from {{ ref('staging_tribal_healtheducation') }}
),

topics_agg as (
    select
        session_id,
        string_agg(topic, ', ' order by topic_sequence) as health_education_topics
    from {{ ref('staging_tribal_healtheducation_topics') }}
    group by session_id
),

locations_pivoted as (
    select
        session_id,
        max(case when location_sequence = 1 then location_name end) as location_1_name,
        max(case when location_sequence = 1 then participants end)  as location_1_participants,
        max(case when location_sequence = 2 then location_name end) as location_2_name,
        max(case when location_sequence = 2 then participants end)  as location_2_participants,
        max(case when location_sequence = 3 then location_name end) as location_3_name,
        max(case when location_sequence = 3 then participants end)  as location_3_participants,
        max(case when location_sequence = 4 then location_name end) as location_4_name,
        max(case when location_sequence = 4 then participants end)  as location_4_participants
    from {{ ref('staging_tribal_healtheducation_locations') }}
    group by session_id
),

joined as (
    select
        s.session_id,
        s.date,
        coalesce(t.health_education_topics, '') as health_education_topics,
        s.area,
        s.village,
        s.session_conducted,
        s.reason_for_not_conducting_session,
        s.number_of_places,
        s.total_number_of_participants,
        s.health_educator_name,
        s.search_driver_name,
        s.village_patil_met,
        s.village_patil_name,
        s.village_patil_feedback,
        s.reason_for_not_meeting_patil,
        s.raw_village_health_education,
        lp.location_1_name,
        lp.location_1_participants,
        lp.location_2_name,
        lp.location_2_participants,
        lp.location_3_name,
        lp.location_3_participants,
        lp.location_4_name,
        lp.location_4_participants
    from staged s
    left join topics_agg t
        on s.session_id = t.session_id
    left join locations_pivoted lp
        on s.session_id = lp.session_id
),

normalized as (
    select
        session_id,
        date,
        health_education_topics,

        -- ── Topic flags (true/false per row for Metabase filtering) ───
        {{ topic_flags('health_education_topics') }},

        -- ── Area & Village ───────────────────────────────────────
        area,
        {{ normalised_village_tribal('village') }} as village,

        -- Backward-compatible area columns
        case when area ilike '%Karwafa%' then {{ normalised_village_tribal('village') }} end as villages_in_karwafa_area,
        case when area ilike '%Pendhari%' then {{ normalised_village_tribal('village') }} end as villages_in_pendhari_area,
        case when area ilike '%Dhanora%' then {{ normalised_village_tribal('village') }} end as villages_in_dhanora_area,
        case when area ilike '%Rangi%' then {{ normalised_village_tribal('village') }} end as villages_in_rangi_area,
        case when area ilike '%Murumgao%' or area ilike '%Murumgaon%' then {{ normalised_village_tribal('village') }} end as villages_in_murumgao_area,

        -- Combined villages column
        coalesce({{ normalised_village_tribal('village') }}, area) as villages,

        session_conducted,
        reason_for_not_conducting_session,
        cast(number_of_places as integer) as number_of_locations,

        location_1_name,
        cast(location_1_participants as integer) as location_1_participants,
        location_2_name,
        cast(location_2_participants as integer) as location_2_participants,
        location_3_name,
        cast(location_3_participants as integer) as location_3_participants,
        location_4_name,
        cast(location_4_participants as integer) as location_4_participants,

        cast(total_number_of_participants as integer) as total_number_of_participants,

        -- ── New fields from Frappe ─────────────────────────────
        health_educator_name,
        search_driver_name,
        village_patil_met,
        village_patil_name,
        village_patil_feedback,
        reason_for_not_meeting_patil,
        raw_village_health_education

    from joined
)

select * from normalized
order by date desc