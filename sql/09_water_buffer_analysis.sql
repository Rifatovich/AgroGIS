
-- 1. Create a unified 100-meter water buffer
CREATE OR REPLACE VIEW agro.v_water_buffer_100m AS
WITH water_geometries AS (
    SELECT ST_Transform(geom, 32637) AS geom
    FROM agro.waterways

    UNION ALL

    SELECT ST_Transform(geom, 32637) AS geom
    FROM agro.water_bodies
),
buffer_union AS (
    SELECT ST_Union(ST_Buffer(geom, 100)) AS geom
    FROM water_geometries
)
SELECT
    1 AS id,
    100 AS buffer_distance_m,
    ST_Transform(
        ST_Multi(
            ST_CollectionExtract(geom, 3)
        ),
        4326
    )::geometry(MultiPolygon, 4326) AS geom
FROM buffer_union;


-- 2. Calculate field intersections with the buffer
CREATE OR REPLACE VIEW agro.v_field_water_buffer AS
WITH intersections AS (
    SELECT
        f.id AS field_id,
        f.osm_id,
        ST_Area(
            ST_Transform(f.geom, 32637)
        ) AS field_area_m2,
        ST_CollectionExtract(
            ST_Intersection(
                ST_Transform(f.geom, 32637),
                ST_Transform(b.geom, 32637)
            ),
            3
        ) AS intersection_geom
    FROM agro.agricultural_fields f
    JOIN agro.v_water_buffer_100m b
        ON ST_Intersects(f.geom, b.geom)
),
areas AS (
    SELECT
        *,
        ST_Area(intersection_geom) AS affected_area_m2
    FROM intersections
)
SELECT
    field_id,
    osm_id,
    field_area_m2 / 10000.0 AS field_area_ha,
    affected_area_m2 / 10000.0 AS affected_area_ha,
    100.0 * affected_area_m2 /
        NULLIF(field_area_m2, 0) AS affected_percent,
    ST_Transform(
        ST_Multi(intersection_geom),
        4326
    )::geometry(MultiPolygon, 4326) AS geom
FROM areas
WHERE affected_area_m2 > 0;


-- 3. General buffer analysis statistics
SELECT
    COUNT(*) AS affected_field_count,
    ROUND(
        SUM(field_area_ha)::numeric, 2
    ) AS total_field_area_ha,
    ROUND(
        SUM(affected_area_ha)::numeric, 2
    ) AS area_inside_buffer_ha,
    ROUND(
        (100.0 * SUM(affected_area_ha) /
        NULLIF(SUM(field_area_ha), 0))::numeric,
        2
    ) AS affected_area_percent
FROM agro.v_field_water_buffer;


-- 4. Top 10 fields by affected area
SELECT
    field_id,
    osm_id,
    ROUND(field_area_ha::numeric, 2)
        AS field_area_ha,
    ROUND(affected_area_ha::numeric, 2)
        AS affected_area_ha,
    ROUND(affected_percent::numeric, 2)
        AS affected_percent
FROM agro.v_field_water_buffer
ORDER BY affected_area_ha DESC
LIMIT 10;


-- 5. Classification by affected area percentage
WITH classified AS (
    SELECT
        affected_area_ha,
        CASE
            WHEN affected_percent <= 10 THEN 1
            WHEN affected_percent <= 25 THEN 2
            WHEN affected_percent <= 50 THEN 3
            ELSE 4
        END AS category
    FROM agro.v_field_water_buffer
)
SELECT
    CASE category
        WHEN 1 THEN 'Up to 10%'
        WHEN 2 THEN '10-25%'
        WHEN 3 THEN '25-50%'
        WHEN 4 THEN 'Over 50%'
    END AS buffer_coverage,
    COUNT(*) AS field_count,
    ROUND(
        SUM(affected_area_ha)::numeric, 2
    ) AS affected_area_ha
FROM classified
GROUP BY category
ORDER BY category;
