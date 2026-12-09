{% snapshot snap_rapnet__diamond_prices %}

{#
    Price history for RapNet stones. fn overwrites rows in place and keeps no history,
    so this snapshot is the only record of past prices (from its first run onward).
    check on usd_price + is_available only: price_vnd also moves when fn runs with a
    different USD rate (no market change), and updated_at moves on every crawl.
    Narrow select keeps each history row small (no diamond_data / gia_info).
#}
{{
    config(
        target_schema='snapshots',
        unique_key='diamond_id',
        strategy='check',
        check_cols=['usd_price', 'is_available'],
        invalidate_hard_deletes=False,
        post_hook=[
            "create index if not exists snap_rapnet__diamond_prices_current_idx on {{ this }} (diamond_id) where dbt_valid_to is null",
            "create index if not exists snap_rapnet__diamond_prices_scd_idx on {{ this }} (dbt_scd_id)",
        ],
    )
}}

select
    diamond_id,
    usd_price,
    price_vnd,
    vnd_per_usd_rate,
    is_available,
    updated_at
from {{ ref('stg_rapnet__diamonds') }}

{% endsnapshot %}
