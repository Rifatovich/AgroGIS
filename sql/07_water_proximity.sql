
-- 1. Fields within 500 meters of water
WITH nearby_fields AS (
    SELECT f.*
    FROM agro.agricultural_fields f
    WHERE EXISTS (
        SELECT 1
        FROM agro.waterways w
        WHERE ST_DWithin(
            ST_Transform(f.geom, 32637),
            ST_Transform(w.geom, 32637),
            500
        )
    )
    OR EXISTS (
        SELECT 1
        FROM agro.water_bodies w
        WHERE ST_DWithin(
            ST_Transform(f.geom, 32637),
            ST_Transform(w.geom, 32637),
            500
        )
    )
)
SELECT
    COUNT(*) AS field_count,
    ROUND(
        (SUM(ST_Area(ST_Transform(geom, 32637)))
        / 10000.0)::numeric, 2
    ) AS total_area_ha,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM agro.agricultural_fields),
        2
    ) AS field_share_percent
FROM nearby_fields;


-- 2. Compare different distance thresholds
WITH distances AS (
    SELECT unnest(
        ARRAY[100, 250, 500, 1000, 2000]
    ) AS distance_m
)
SELECT
    d.distance_m,
    COUNT(f.id) AS field_count,
    ROUND(
        100.0 * COUNT(f.id) /
        (SELECT COUNT(*) FROM agro.agricultural_fields),
        2
    ) AS field_share_percent
FROM distances d
LEFT JOIN agro.agricultural_fields f
    ON (
        EXISTS (
            SELECT 1
            FROM agro.waterways w
            WHERE ST_DWithin(
                ST_Transform(f.geom, 32637),
                ST_Transform(w.geom, 32637),
                d.distance_m
            )
        )
        OR EXISTS (
            SELECT 1
            FROM agro.water_bodies w
            WHERE ST_DWithin(
                ST_Transform(f.geom, 32637),
                ST_Transform(w.geom, 32637),
                d.distance_m
            )
        )
    )
GROUP BY d.distance_m
ORDER BY d.distance_m;
