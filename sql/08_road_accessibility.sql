
-- 1. Create a view with the nearest road for each field
CREATE OR REPLACE VIEW agro.v_field_road_accessibility AS
SELECT
    f.id AS field_id,
    f.osm_id,
    f.name,
    f.landuse,
    ST_Area(
        ST_Transform(f.geom, 32637)
    ) / 10000.0 AS area_ha,
    r.road_id,
    r.road_name,
    r.highway,
    r.distance_m,
    f.geom
FROM agro.agricultural_fields f
CROSS JOIN LATERAL (
    SELECT
        r.id AS road_id,
        r.name AS road_name,
        r.highway,
        ST_Distance(
            ST_Transform(f.geom, 32637),
            ST_Transform(r.geom, 32637)
        ) AS distance_m
    FROM agro.roads r
    ORDER BY
        ST_Transform(r.geom, 32637)
        <-> ST_Transform(f.geom, 32637)
    LIMIT 1
) r;


-- 2. General road accessibility statistics
SELECT
    COUNT(*) AS field_count,
    ROUND(
        AVG(distance_m)::numeric, 2
    ) AS average_distance_m,
    ROUND(
        MIN(distance_m)::numeric, 2
    ) AS min_distance_m,
    ROUND(
        MAX(distance_m)::numeric, 2
    ) AS max_distance_m
FROM agro.v_field_road_accessibility;


-- 3. Accessibility categories
WITH classified AS (
    SELECT
        field_id,
        area_ha,
        CASE
            WHEN distance_m <= 100 THEN 1
            WHEN distance_m <= 500 THEN 2
            WHEN distance_m <= 1000 THEN 3
            ELSE 4
        END AS category
    FROM agro.v_field_road_accessibility
)
SELECT
    CASE category
        WHEN 1 THEN 'Up to 100 m'
        WHEN 2 THEN '100-500 m'
        WHEN 3 THEN '500-1000 m'
        WHEN 4 THEN 'Over 1000 m'
    END AS accessibility,
    COUNT(*) AS field_count,
    ROUND(
        SUM(area_ha)::numeric, 2
    ) AS total_area_ha,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM agro.agricultural_fields),
        2
    ) AS field_share_percent
FROM classified
GROUP BY category
ORDER BY category;


-- 4. Top 10 fields farthest from roads
SELECT
    field_id,
    osm_id,
    ROUND(area_ha::numeric, 2) AS area_ha,
    road_id,
    road_name,
    highway,
    ROUND(distance_m::numeric, 2) AS distance_m
FROM agro.v_field_road_accessibility
ORDER BY distance_m DESC
LIMIT 10;
