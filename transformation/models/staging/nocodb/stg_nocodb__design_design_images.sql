{{ config(
    materialized='view',
    schema='staging'
) }}

SELECT
    id::bigint AS image_id,
    design_id::bigint,
    material_color,
    retouch,
    images,
    videos,
    render_images,
    try_on_images,
    _4view,
    {{ safe_cast_boolean('tick_sync_to_haravan') }} AS tick_sync_to_haravan,
    note,
    {{ safe_cast_timestamp('database_created_at') }} AS created_at,
    {{ safe_cast_timestamp('database_updated_at') }} AS updated_at,
    _db_updated_at::timestamp,
    _dlt_load_id,
    _dlt_id,
    -- appended last: CREATE OR REPLACE VIEW can only add trailing columns,
    -- not reorder existing ones (video was a new column added 2026-12).
    video

FROM {{ source('nocodb', 'design_design_images') }}
