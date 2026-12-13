{{ config(
    materialized='table',
    schema='intermediate',
    indexes=[{"columns": ["design_id", "material_color"]}]
) }}

-- Ecom design media — per (design, material_color) arrays of CDN-rewritten URLs.
-- design_images.retouch (images) and design_images.video (videos) are NocoDB Attachment
-- columns: JSON arrays of {url,...} objects. We extract each url, rewrite the workplace R2
-- host (https://jemmia-workplace.<hash>.r2.cloudflarestorage.com) to the CDN host
-- (https://cdn.jemmia.vn), and aggregate per material_color.
-- Grain: 1 row per (design_id, material_color).
WITH image_elements AS (
    SELECT
        di.design_id,
        di.material_color,
        (elem ->> 'url') AS url
    FROM {{ ref('stg_nocodb__design_design_images') }} di
    CROSS JOIN LATERAL jsonb_array_elements(di.retouch::jsonb) AS elem
    WHERE di.retouch IS NOT NULL
      AND jsonb_typeof(di.retouch::jsonb) = 'array'
      AND di.design_id IS NOT NULL
),

video_elements AS (
    SELECT
        di.design_id,
        di.material_color,
        (elem ->> 'url') AS url
    FROM {{ ref('stg_nocodb__design_design_images') }} di
    CROSS JOIN LATERAL jsonb_array_elements(di.video::jsonb) AS elem
    WHERE di.video IS NOT NULL
      AND jsonb_typeof(di.video::jsonb) = 'array'
      AND di.design_id IS NOT NULL
),

images_agg AS (
    SELECT
        design_id,
        material_color,
        array_agg(
            regexp_replace(
                url,
                -- NocoDB R2 urls come in two shapes: subdomain-style
                -- (https://jemmia-workplace.<hash>.r2.cloudflarestorage.com/...) and
                -- path-style (https://<hash>.r2.cloudflarestorage.com/jemmia-workplace/...).
                -- Both map to the CDN host, keeping the /nc/uploads/... path.
                '^https://(jemmia-workplace\.)?[0-9a-f]+\.r2\.cloudflarestorage\.com(/jemmia-workplace)?',
                'https://cdn.jemmia.vn'
            )
            ORDER BY url
        ) AS images
    FROM image_elements
    WHERE url IS NOT NULL
    GROUP BY design_id, material_color
),

videos_agg AS (
    SELECT
        design_id,
        material_color,
        array_agg(
            regexp_replace(
                url,
                '^https://(jemmia-workplace\.)?[0-9a-f]+\.r2\.cloudflarestorage\.com(/jemmia-workplace)?',
                'https://cdn.jemmia.vn'
            )
            ORDER BY url
        ) AS videos
    FROM video_elements
    WHERE url IS NOT NULL
    GROUP BY design_id, material_color
)

SELECT
    COALESCE(i.design_id, v.design_id)          AS design_id,
    COALESCE(i.material_color, v.material_color) AS material_color,
    i.images,
    v.videos
FROM images_agg i
FULL OUTER JOIN videos_agg v
    ON  v.design_id = i.design_id
    AND v.material_color IS NOT DISTINCT FROM i.material_color
