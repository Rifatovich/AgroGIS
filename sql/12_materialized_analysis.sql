
BEGIN;

-- Create materialized analytical view
CREATE MATERIALIZED VIEW IF NOT EXISTS agro.mv_field_analysis AS
SELECT *
FROM agro.v_field_analysis;

-- Unique field identifier
CREATE UNIQUE INDEX IF NOT EXISTS idx_mv_field_analysis_id
ON agro.mv_field_analysis (field_id);

-- Spatial index
CREATE INDEX IF NOT EXISTS idx_mv_field_analysis_geom
ON agro.mv_field_analysis USING GIST (geom);

-- Attribute indexes
CREATE INDEX IF NOT EXISTS idx_mv_field_analysis_area
ON agro.mv_field_analysis (area_ha);

CREATE INDEX IF NOT EXISTS idx_mv_field_analysis_road
ON agro.mv_field_analysis (road_distance_m);

CREATE INDEX IF NOT EXISTS idx_mv_field_analysis_water
ON agro.mv_field_analysis (water_distance_m);

CREATE INDEX IF NOT EXISTS idx_mv_field_analysis_buffer
ON agro.mv_field_analysis (water_buffer_percent);

-- Update planner statistics
ANALYZE agro.mv_field_analysis;

COMMIT;

-- Verify materialized data
SELECT
    COUNT(*) AS field_count,
    COUNT(DISTINCT field_id) AS unique_fields,
    COUNT(*) FILTER (
        WHERE road_distance_m IS NULL
    ) AS missing_road_distance,
    COUNT(*) FILTER (
        WHERE water_distance_m IS NULL
    ) AS missing_water_distance
FROM agro.mv_field_analysis;

-- Verify analytical results
SELECT
    COUNT(*) AS selected_field_count,
    ROUND(SUM(area_ha)::numeric, 2) AS total_area_ha
FROM agro.mv_field_analysis
WHERE area_ha >= 50
  AND road_distance_m <= 500
  AND water_distance_m <= 500;
