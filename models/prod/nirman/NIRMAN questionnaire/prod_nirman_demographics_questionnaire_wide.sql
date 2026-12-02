{{ config(materialized='table') }}

-- ─────────────────────────────────────────────────────────────────────────────
-- PROD NIRMAN DEMOGRAPHICS & QUESTIONNAIRE WIDE
-- ─────────────────────────────────────────────────────────────────────────────
-- Combines each participant's full demographic profile with all questionnaire
-- responses across Level 0.1 (Pre & Post), Level 0.2 (Post), and Level 0.3 (Post)
-- into a single consolidated row per Participant ID.
-- ─────────────────────────────────────────────────────────────────────────────

{% set excluded_cols = [
    'participant_id',
    'participant_name',
    'workshop_name',
    'batch',
    'workshop_level',
    'workshop_phase'
] %}

{% set phases = [
    ('0.1 Pre', 'q01_pre', 0.1, 'Pre'),
    ('0.1 Post', 'q01_post', 0.1, 'Post'),
    ('0.2 Post', 'q02_post', 0.2, 'Post'),
    ('0.3 Post', 'q03_post', 0.3, 'Post')
] %}

{% if execute %}
    {% set q_relation = ref('prod_nirman_questionnaire') %}
    {% set all_cols = adapter.get_columns_in_relation(q_relation) %}
    {% set col_names = [] %}
    {% for col in all_cols %}
        {% if col.name not in excluded_cols %}
            {% do col_names.append(col.name) %}
        {% endif %}
    {% endfor %}

    {# Identify active questions per phase (excluding completely empty/zero columns) #}
    {% set phase_cols = {} %}
    {% for phase_prefix, phase_alias, w_lvl, w_phase in phases %}
        {% set check_sql %}
            select
                {% for col in col_names %}
                {%- if col == "All things considered, how satisfied are you with your life as a whole? (0-10)" %}
                count(case when "{{ col }}" is not null and trim(cast("{{ col }}" as text)) not in ('', 'None', 'NA', 'N/A') then 1 end) as "{{ col }}"{% if not loop.last %},{% endif %}
                {%- else %}
                count(case when "{{ col }}" is not null and trim(cast("{{ col }}" as text)) not in ('', '0', 'None', 'NA', 'N/A') then 1 end) as "{{ col }}"{% if not loop.last %},{% endif %}
                {%- endif %}
                {% endfor %}
            from {{ q_relation }}
            where workshop_level = {{ w_lvl }} and workshop_phase = '{{ w_phase }}'
        {% endset %}
        {% set results = run_query(check_sql) %}
        {% set active_for_phase = [] %}
        {% if results and results.columns %}
            {% for col in col_names %}
                {% set val = results.columns[col].values()[0] %}
                {% if val and val > 0 %}
                    {% do active_for_phase.append(col) %}
                {% endif %}
            {% endfor %}
        {% endif %}
        {% do phase_cols.update({phase_alias: active_for_phase}) %}
    {% endfor %}
{% else %}
    {% set phase_cols = {} %}
{% endif %}

with demographics as (
    select * from {{ ref('prod_nirman_demographics') }}
),

q01_pre as (
    select * from {{ ref('prod_nirman_questionnaire') }}
    where workshop_level = 0.1 and workshop_phase = 'Pre'
),

q01_post as (
    select * from {{ ref('prod_nirman_questionnaire') }}
    where workshop_level = 0.1 and workshop_phase = 'Post'
),

q02_post as (
    select * from {{ ref('prod_nirman_questionnaire') }}
    where workshop_level = 0.2 and workshop_phase = 'Post'
),

q03_post as (
    select * from {{ ref('prod_nirman_questionnaire') }}
    where workshop_level = 0.3 and workshop_phase = 'Post'
)

select
    -- ── Participant Demographics ──────────────────────────────────────────────
    d."Participant ID",
    case
        when d."Participant ID" ~ '^[0-9]+$' then d."Participant ID"::bigint
        else nullif(regexp_replace(d."Participant ID", '[^0-9]', '', 'g'), '')::bigint
    end as "Participant ID (Num)",
    d."Name",
    d."Gender",
    d."Batch",
    d."Current Age",
    d."Age at Workshop",
    d."Workshop",
    d."Workshop Type",
    d."Workshop Month and Year",
    d."Workshop Month",
    d."Workshop Month Num",
    d."Workshop Financial Year",
    d."Workshops Attended",
    d."Educational Stream",
    d."Current Status of Work",
    d."Person Years of Social Contribution as on 31st March latest",
    d."Person Years of Social Contribution as on 31st Mar'25",
    d."Started SIW in 2025-26",
    d."Started SIW in 2026-27",

    -- ── Normalised location ───────────────────────────────────────────────────
    d."Native State",
    d."Native District",
    d."Native Tehsil/Town",

    d."Point 2 Workshop Name",
    d."Point 2 Workshop Attended",
    d."Point 3 Workshop Name",
    d."Point 3 Workshop Attended"

    -- ── Multi-Phase Questionnaire Responses ──────────────────────────────────
    {%- for phase_prefix, phase_alias, w_lvl, w_phase in phases %}
    {%- for col_name in phase_cols.get(phase_alias, []) %}
        {%- if col_name == "During my productive lifetime I plan to engage in social contribution" %}
    , nullif(trim({{ phase_alias }}."{{ col_name }}"), '') as "{{ phase_prefix }} - {{ col_name }}"
        {%- elif col_name == "All things considered, how satisfied are you with your life as a whole? (0-10)" %}
    , case
        when {{ phase_alias }}."{{ col_name }}" is null or trim(cast({{ phase_alias }}."{{ col_name }}" as text)) in ('', 'None', 'NA', 'N/A') then null
        when trim(cast({{ phase_alias }}."{{ col_name }}" as text)) ~ '^[0-9]+(\.[0-9]+)?$'
         and trim(cast({{ phase_alias }}."{{ col_name }}" as text))::numeric between 0 and 10
            then trim(cast({{ phase_alias }}."{{ col_name }}" as text))::numeric
        else null
      end as "{{ phase_prefix }} - {{ col_name }}"
        {%- else %}
    , case
        when {{ phase_alias }}."{{ col_name }}" is null or trim(cast({{ phase_alias }}."{{ col_name }}" as text)) in ('', '0', 'None', 'NA', 'N/A') then null
        when trim(cast({{ phase_alias }}."{{ col_name }}" as text)) ~ '^-?[0-9]+(\.[0-9]+)?$' then trim(cast({{ phase_alias }}."{{ col_name }}" as text))::numeric
        else null
      end as "{{ phase_prefix }} - {{ col_name }}"
        {%- endif %}
    {%- endfor %}
    {%- endfor %}

from demographics d
left join q01_pre  on d."Participant ID" = q01_pre.participant_id
left join q01_post on d."Participant ID" = q01_post.participant_id
left join q02_post on d."Participant ID" = q02_post.participant_id
left join q03_post on d."Participant ID" = q03_post.participant_id
order by "Participant ID (Num)" asc nulls last, d."Participant ID" asc


