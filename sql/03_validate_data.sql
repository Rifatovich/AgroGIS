
-- Combine spatial layers for validation
WITH all_objects AS (
    SELECT 'districts' AS layer, geom
    FROM agro.districts

    UNION ALL

    SELECT 'agricultural_fields', geom
    FROM agro.agricultural_fields

    UNION ALL

    SELECT 'roads', geom
    FROM agro.roads

    UNION ALL

    SELECT 'waterways', geom
    FROM agro.waterways

    UNION ALL

    SELECT 'water_bodies', geom
    FROM agro.water_bodies
)

-- Check geometry validity and coordinate systems
SELECT
    layer,
    COUNT(*) AS total,
    COUNT(*) FILTER (
        WHERE NOT ST_IsValid(geom)
    ) AS invalid,
    COUNT(*) FILTER (
        WHERE ST_IsEmpty(geom)
    ) AS empty,
    COUNT(*) FILTER (
        WHERE ST_SRID(geom) <> 4326
    ) AS wrong_srid
FROM all_objects
GROUP BY layer
ORDER BY layer;


-- Check spatial membership in the district
WITH all_features AS (
    SELECT 'agricultural_fields' AS layer,
           district_id, geom
    FROM agro.agricultural_fields

    UNION ALL

    SELECT 'roads', district_id, geom
    FROM agro.roads

    UNION ALL

    SELECT 'waterways', district_id, geom
    FROM agro.waterways

    UNION ALL

    SELECT 'water_bodies', district_id, geom
    FROM agro.water_bodies
)

SELECT
    f.layer,
    COUNT(*) AS total,
    COUNT(*) FILTER (
        WHERE NOT ST_CoveredBy(f.geom, d.geom)
    ) AS outside_district,
    COUNT(*) FILTER (
        WHERE NOT ST_CoveredBy(
            ST_Transform(f.geom, 32637),
            ST_Buffer(ST_Transform(d.geom, 32637), 0.1)
        )
    ) AS outside_tolerance
FROM all_features f
JOIN agro.districts d
    ON f.district_id = d.id
GROUP BY f.layer
ORDER BY f.layer;


-- Check database indexes
SELECT
    tablename,
    indexname,
    indexdef
FROM pg_indexes
WHERE schemaname = 'agro'
ORDER BY tablename, indexname;
