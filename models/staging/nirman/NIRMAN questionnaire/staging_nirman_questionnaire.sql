{{ config(materialized='table') }}

-- Stage 1: Extract raw questionnaire data using dynamic column generation
-- Column counts: carrer(8) + criteria(9) + insecurities(10) + social_contribution(1)
--              + question(184) + finance(5) = 217 response columns
with raw_questionnaire as (
    select
        participant_id,
        participant_name,
        workshop_name,
        workshop_phase,
        -- batch arrives as '17', '10.2' or 'N17' (Nirman-prefixed from the
        -- N17 sheets); strip the prefix so workshop_level can be derived downstream
        {%- set batch_num = "nullif(regexp_replace(batch, '[^0-9.]', '', 'g'), '')::numeric" %}
        case
            when {{ batch_num }} < 10 then '0' || ({{ batch_num }})::text
            else ({{ batch_num }})::text
        end as batch,

        -- Career columns (8 total: carrer_1 to carrer_8)
        -- Note: source has 'carrer' typo — preserved for compatibility
        {% for i in range(1, 9) %}
        carrer_{{ i }},
        {% endfor %}

        -- Criteria columns (9 total: criteria_1 to criteria_9)
        {% for i in range(1, 10) %}
        criteria_{{ i }},
        {% endfor %}

        -- Insecurities columns (10 total: insecurities_1 to insecurities_10)
        {% for i in range(1, 11) %}
        insecurities_{{ i }},
        {% endfor %}

        -- Social contribution (standardized values)
        case 
            when lower(trim(social_contribution)) in ('occasionally', 'occasionaly') then 'Occasionally'
            when lower(trim(social_contribution)) like 'part time%' then 'Part time'
            when lower(trim(social_contribution)) like '%monitory contribution%' then 'Monetary contribution'
            else social_contribution
        end as social_contribution,

        -- Question columns (184 total: question_1 to question_184)
        {% for i in range(1, 184) %}
        question_{{ i }},
        {% endfor %}
        -- question_184 (0-10 life satisfaction): keep valid 0-10 answers, keep blanks/others NULL
        case
            when trim(cast(question_184 as text)) ~ '^[0-9]+(\.0+)?$'
             and trim(cast(question_184 as text))::numeric between 0 and 10
                then trim(cast(question_184 as text))::numeric::int
            else null::int
        end as question_184,

        -- Finance columns (5 total: finance_1 to finance_5)
        {% for i in range(1, 6) %}
        finance_{{ i }}{% if not loop.last %},{% endif %}
        {% endfor %}

    from {{ source('staging_nirman_questionnaire', 'staging_nirman_questionnaire') }}
)

select * from raw_questionnaire