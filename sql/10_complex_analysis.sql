
-- 1. Distance to the nearest water object
CREATE OR REPLACE VIEW agro.v_field_water_proximity AS
SELECT
    f.id AS field_id,
    LEAST(
        w.distance_m,
        b.distance_m
    ) AS water_distance_m
FROM agro.agricultural_fields f
LEFT JOIN LATERAL (
    SELECT
        ST_Distance(
            ST_Transform(f.geom, 32637),
            ST_Transform(w.geom, 32637)
        ) AS distance_m
    FROM agro.waterways w
    ORDER BY
        ST_Transform(w.geom, 32637)
        <-> ST_Transform(f.geom, 32637)
    LIMIT 1
) w ON TRUE
LEFT JOIN LATERAL (
    SELECT
        ST_Distance(
            ST_Transform(f.geom, 32637),
            ST_Transform(b.geom, 32637)
        ) AS distance_m
    FROM agro.water_bodies b
    ORDER BY
        ST_Transform(b.geom, 32637)
        <-> ST_Transform(f.geom, 32637)
    LIMIT 1
) b ON TRUE;


-- 2. Unified analytical view
CREATE OR REPLACE VIEW agro.v_field_analysis AS
SELECT
    r.field_id,
    r.osm_id,
    r.name,
    r.landuse,
    r.area_ha,
    r.road_id,
    r.road_name,
    r.highway,
    r.distance_m AS road_distance_m,
    w.water_distance_m,
    COALESCE(
        b.affected_area_ha, 0
    ) AS water_buffer_area_ha,
    COALESCE(
        b.affected_percent, 0
    ) AS water_buffer_percent,
    r.geom
FROM agro.v_field_road_accessibility r
JOIN agro.v_field_water_proximity w
    ON r.field_id = w.field_id
LEFT JOIN agro.v_field_water_buffer b
    ON r.field_id = b.field_id;


-- 3. Verify the unified view
SELECT
    COUNT(*) AS field_count,
    COUNT(DISTINCT field_id) AS unique_fields,
    COUNT(*) FILTER (
        WHERE road_distance_m IS NULL
    ) AS missing_road_distance,
    COUNT(*) FILTER (
        WHERE water_distance_m IS NULL
    ) AS missing_water_distance,
    COUNT(*) FILTER (
        WHERE water_buffer_percent > 0
    ) AS fields_inside_buffer
FROM agro.v_field_analysis;


-- 4. Complex search statistics
WITH selected_fields AS (
    SELECT *
    FROM agro.v_field_analysis
    WHERE area_ha >= 50
      AND road_distance_m <= 500
      AND water_distance_m <= 500
)
SELECT
    COUNT(*) AS selected_field_count,
    ROUND(
        SUM(area_ha)::numeric, 2
    ) AS total_area_ha,
    ROUND(
        AVG(road_distance_m)::numeric, 2
    ) AS average_road_distance_m,
    ROUND(
        AVG(water_distance_m)::numeric, 2
    ) AS average_water_distance_m,
    ROUND(
        100.0 * COUNT(*) /
        (SELECT COUNT(*) FROM agro.agricultural_fields),
        2
    ) AS field_share_percent
FROM selected_fields;


-- 5. Top 10 fields matching the search criteria
SELECT
    field_id,
    osm_id,
    ROUND(area_ha::numeric, 2)
        AS area_ha,
    ROUND(road_distance_m::numeric, 2)
        AS road_distance_m,
    ROUND(water_distance_m::numeric, 2)
        AS water_distance_m,
    ROUND(water_buffer_percent::numeric, 2)
        AS water_buffer_percent
FROM agro.v_field_analysis
WHERE area_ha >= 50
  AND road_distance_m <= 500
  AND water_distance_m <= 500
ORDER BY area_ha DESC
LIMIT 10;
