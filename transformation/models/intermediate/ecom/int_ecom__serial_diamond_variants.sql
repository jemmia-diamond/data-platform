{{ config(
    materialized='view',
    schema='intermediate'
) }}

-- Haravan RING-SETTING variants that are part of a jewelry+diamond combo — a serial of the variant
-- is linked to a diamond via the NocoDB variant_serials_diamonds bridge. These are excluded from the
-- ecom jewelry variant feed (legacy excludeSerialsDiamondsSql).
--
-- Scope: ONLY plain ring settings ('Nhẫn Nam','Nhẫn Nữ','Nhẫn Unisex' = "Vỏ Nhẫn") use the
-- empty-setting / pick-your-own-diamond model, where a serial with a mounted diamond is a sold/
-- assembled finished piece that must not show in the empty-setting listing. Complete-combo products
-- — earrings, pendants, necklaces, bracelets, and the "... Nguyên Chiếc" whole rings — are sold WITH
-- their diamonds, so a mounted serial IS the sellable product and must stay visible (not excluded).
-- Grain: 1 row per excluded Haravan variant_id.
SELECT DISTINCT wv.haravan_variant_id
FROM {{ ref('stg_nocodb__variants') }} wv
INNER JOIN {{ ref('stg_nocodb__variant_serials') }} vs
    ON vs.variant_id = wv.variant_id
INNER JOIN {{ ref('stg_nocodb__variant_serials_diamonds') }} vsd
    ON vsd.serial_id = vs.serial_id
INNER JOIN {{ ref('stg_haravan__products') }} hp
    ON hp.product_id = wv.haravan_product_id
WHERE wv.haravan_variant_id IS NOT NULL
  AND hp.product_type IN ('Nhẫn Nam', 'Nhẫn Nữ', 'Nhẫn Unisex')
