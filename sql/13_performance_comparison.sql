
-- 1. Original analytical view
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


-- 2. Materialized analytical view
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    field_id,
    area_ha,
    road_distance_m,
    water_distance_m,
    water_buffer_percent
FROM agro.mv_field_analysis
WHERE area_ha >= 50
  AND road_distance_m <= 500
  AND water_distance_m <= 500
ORDER BY area_ha DESC;
