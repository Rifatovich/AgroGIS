
-- 1. Check spatial index usage
EXPLAIN (ANALYZE, BUFFERS)
SELECT id
FROM agro.agricultural_fields
WHERE ST_DWithin(
    ST_Transform(geom, 32637),
    ST_Transform(
        ST_SetSRID(
            ST_MakePoint(39.2, 45.2),
            4326
        ),
        32637
    ),
    1000
);


-- 2. Check nearest-road search performance
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    field_id,
    road_id,
    distance_m
FROM agro.v_field_road_accessibility;


-- 3. Measure complex analytical query performance
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    field_id,
    area_ha,
    road_distance_m,
    water_distance_m,
    water_buffer_percent
FROM agro.v_field_analysis
WHERE area_ha >= 50
  AND road_distance_m <= 500
  AND water_distance_m <= 500
ORDER BY area_ha DESC;
