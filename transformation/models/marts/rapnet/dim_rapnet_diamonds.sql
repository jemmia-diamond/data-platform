{{ config(
    materialized='table',
    indexes=[{'columns': ['diamond_id'], 'unique': True}],
) }}

-- Current state of every RapNet stone, for Metabase (no raw JSON).
select
    diamond_id,
    gia_report_no,
    gia_certificate_number,
    shape,
    color,
    clarity,
    carat,
    measurements,
    mm,
    depth_percent,
    usd_price,
    price_vnd,
    vnd_per_usd_rate,
    location_country,
    country,
    is_available,
    shade,
    key_to_symbols,
    inclusions,
    rapnet_date_updated,
    created_at,
    updated_at
from {{ ref('stg_rapnet__diamonds') }}
