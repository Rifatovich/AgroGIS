
-- 1. General agricultural field statistics
WITH field_areas AS (
    SELECT
        id,
        ST_Area(
            ST_Transform(geom, 32637)
        ) / 10000.0 AS area_ha
    FROM agro.agricultural_fields
)
SELECT
    COUNT(*) AS field_count,
    ROUND(SUM(area_ha)::numeric, 2) AS total_area_ha,
    ROUND(AVG(area_ha)::numeric, 2) AS average_area_ha,
    ROUND(MIN(area_ha)::numeric, 6) AS min_area_ha,
    ROUND(MAX(area_ha)::numeric, 2) AS max_area_ha
FROM field_areas;


-- 2. Agricultural land coverage
WITH district_area AS (
    SELECT
        ST_Area(
            ST_Transform(geom, 32637)
        ) AS area_m2
    FROM agro.districts
),
agricultural_area AS (
    SELECT
        ST_Area(
            ST_Union(ST_Transform(geom, 32637))
        ) AS area_m2
    FROM agro.agricultural_fields
)
SELECT
    ROUND(
        d.area_m2::numeric / 10000, 2
    ) AS district_area_ha,
    ROUND(
        a.area_m2::numeric / 10000, 2
    ) AS agricultural_area_ha,
    ROUND(
        (100.0 * a.area_m2 / d.area_m2)::numeric, 2
    ) AS agricultural_share_percent
FROM district_area d
CROSS JOIN agricultural_area a;


-- 3. Top 10 largest agricultural fields
SELECT
    id,
    osm_id,
    name,
    landuse,
    ROUND(
        (ST_Area(ST_Transform(geom, 32637))
        / 10000.0)::numeric, 2
    ) AS area_ha
FROM agro.agricultural_fields
ORDER BY area_ha DESC
LIMIT 10;


-- 4. Statistics by land use type
SELECT
    landuse,
    COUNT(*) AS field_count,
    ROUND(
        (SUM(ST_Area(ST_Transform(geom, 32637)))
        / 10000.0)::numeric, 2
    ) AS total_area_ha
FROM agro.agricultural_fields
GROUP BY landuse
ORDER BY total_area_ha DESC;

-- 5. Check very small agricultural polygons
SELECT
    id,
    osm_id,
    ROUND(
        ST_Area(ST_Transform(geom, 32637))::numeric,
        6
    ) AS area_m2
FROM agro.agricultural_fields
ORDER BY area_m2
LIMIT 5;