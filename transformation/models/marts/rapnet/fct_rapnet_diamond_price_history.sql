{{ config(
    materialized='table',
    indexes=[{'columns': ['diamond_id', 'valid_from']}],
) }}

-- One row per stone per price/availability period, from the snapshot.
-- History starts at the snapshot's first run; earlier prices were never kept by fn.
select
    h.diamond_id,
    d.shape,
    d.color,
    d.clarity,
    d.carat,
    d.mm,
    h.usd_price,
    h.price_vnd,
    h.vnd_per_usd_rate,
    h.is_available,
    h.dbt_valid_from as valid_from,
    h.dbt_valid_to as valid_to,
    h.dbt_valid_to is null as is_current
from {{ ref('snap_rapnet__diamond_prices') }} as h
left join {{ ref('dim_rapnet_diamonds') }} as d
    on d.diamond_id = h.diamond_id
