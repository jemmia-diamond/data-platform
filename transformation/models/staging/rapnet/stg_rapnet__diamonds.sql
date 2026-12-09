{{ config(materialized='view') }}

-- One row per RapNet stone with the useful fields parsed out of diamond_data.
-- 2024-era rows have an empty diamond_data, so every parsed field is nullable.
with source as (
    select * from {{ source('rapnet', 'diamonds_prod') }}
),

extracted as (
    select
        diamond_id,
        gia_report_no,
        nullif(diamond_data ->> 'giaCertificateNumber', '') as gia_certificate_number,
        nullif(diamond_data ->> 'shape', '') as shape,
        nullif(diamond_data ->> 'color', '') as color,
        nullif(diamond_data ->> 'clarity', '') as clarity,
        diamond_data ->> 'displaySize' as carat_text,
        nullif(diamond_data ->> 'displayMeasurments', '') as measurements,
        regexp_replace(diamond_data -> 'displayPrice' ->> 'displayUsedTotalPrice', '[$,]', '', 'g') as usd_price_text,
        replace(diamond_data ->> 'displayDepthPercent', '%', '') as depth_percent_text,
        nullif(diamond_data ->> 'displayDateUpdated', '') as rapnet_date_updated,
        nullif(diamond_data -> 'location' ->> 'country', '') as location_country,
        country,
        price as price_vnd,
        is_available,
        shade,
        key_to_symbols,
        inclusions,
        gia_info,
        created_at,
        updated_at
    from source
)

select
    diamond_id,
    gia_report_no,
    gia_certificate_number,
    shape,
    color,
    clarity,
    case when carat_text ~ '^[0-9]+(\.[0-9]+)?$' then carat_text::numeric end as carat,
    measurements,
    -- Round: "6.42-6.46x4.04" (min-max diameter x depth); fancy: "7.48x4.98x3.03" (L x W x D).
    -- mm = the first number, i.e. the minimum diameter for rounds ("4ly5" = 4.50-4.59).
    substring(measurements from '^([0-9]+(\.[0-9]+)?)')::numeric as mm,
    case when usd_price_text ~ '^[0-9]+$' then usd_price_text::bigint end as usd_price,
    price_vnd,
    -- fn computes price_vnd = trunc(usd × rate × 1.16 / 0.9); the rate is a per-run input that is not stored.
    case
        when usd_price_text ~ '^[0-9]+$' and usd_price_text::bigint > 0
            then round(price_vnd * 0.9 / 1.16 / usd_price_text::bigint)
    end as vnd_per_usd_rate,
    case when depth_percent_text ~ '^[0-9]+(\.[0-9]+)?$' then depth_percent_text::numeric end as depth_percent,
    rapnet_date_updated,
    location_country,
    country,
    is_available,
    shade,
    key_to_symbols,
    inclusions,
    gia_info,
    -- fn writes UTC into timestamp-without-tz columns.
    created_at at time zone 'UTC' as created_at,
    updated_at at time zone 'UTC' as updated_at
from extracted
