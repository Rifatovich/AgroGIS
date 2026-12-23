
BEGIN;

CREATE INDEX IF NOT EXISTS idx_fields_geom_metric
    ON agro.agricultural_fields
    USING GIST (ST_Transform(geom, 32637));

CREATE INDEX IF NOT EXISTS idx_roads_geom_metric
    ON agro.roads
    USING GIST (ST_Transform(geom, 32637));

CREATE INDEX IF NOT EXISTS idx_waterways_geom_metric
    ON agro.waterways
    USING GIST (ST_Transform(geom, 32637));

CREATE INDEX IF NOT EXISTS idx_water_bodies_geom_metric
    ON agro.water_bodies
    USING GIST (ST_Transform(geom, 32637));

ANALYZE agro.agricultural_fields;
ANALYZE agro.roads;
ANALYZE agro.waterways;
ANALYZE agro.water_bodies;

COMMIT;
