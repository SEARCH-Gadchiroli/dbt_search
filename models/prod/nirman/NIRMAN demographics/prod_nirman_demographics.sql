{{ config(materialized='table') }}

with demographics as (
    select * from {{ ref('staging_nirman_demographics') }}
),

final as (
    select
        participant_id                              as "Participant ID",
        name                                        as "Name",
        gender                                      as "Gender",
        batch                                       as "Batch",
        current_age                                 as "Current Age",
        age_at_workshop                             as "Age at Workshop",
        workshop                                    as "Workshop",
        workshop_type                               as "Workshop Type",
        workshop_month_year                         as "Workshop Month and Year",
        workshop_month                              as "Workshop Month",
        workshop_month_num                          as "Workshop Month Num",
        workshop_fy                                 as "Workshop Financial Year",
        workshops_attended                          as "Workshops Attended",
        educational_stream                          as "Educational Stream",
        educational_stream_1                        as "Educational Stream 1",
        current_status_of_work                      as "Current Status of Work",
        person_years_social_action                  as "Person Years of Social Contribution as on 31st March latest",
        person_years_social_action_2025             as "Person Years of Social Contribution as on 31st Mar'25",
        started_siw_in_2025_26                      as "Started SIW in 2025-26",
        started_siw_in_2026_27                      as "Started SIW in 2026-27",
        education_status                            as "Education_Status",

        -- ── Normalised location (from master data) ───────────────────────
        native_state                                as "Native State",
        native_district                             as "Native District",
        native_tehsiltown                           as "Native Tehsil/Town",

        -- ── Raw originals (for audit / QA) ───────────────────────────────
        raw_native_state                            as "Raw Native State",
        raw_native_district                         as "Raw Native District",
        raw_native_tehsil                           as "Raw Native Tehsil",

        -- ── Data-quality flags ────────────────────────────────────────────
        state_match_status                          as "State Match Status",
        district_match_status                       as "District Match Status",
        tehsil_match_method                         as "Tehsil Match Method",

        point_2_workshop_name                       as "Point 2 Workshop Name",
        point_2_workshop_invited                    as "Point 2 Workshop Invited",
        point_2_workshop_attended                   as "Point 2 Workshop Attended",
        point_3_workshop_name                       as "Point 3 Workshop Name",
        point_3_workshop_invited                    as "Point 3 Workshop Invited",
        point_3_workshop_attended                   as "Point 3 Workshop Attended"

    from demographics
)

select * from final
order by "Participant ID"