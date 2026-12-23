BEGIN;

CREATE EXTENSION IF NOT EXISTS postgis;

CREATE SCHEMA IF NOT EXISTS agro;

-- Administrative districts
CREATE TABLE IF NOT EXISTS agro.districts (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    osm_id BIGINT NOT NULL UNIQUE,
    name TEXT NOT NULL,
    geom geometry(MultiPolygon, 4326) NOT NULL,

    CHECK (ST_IsValid(geom)),
    CHECK (NOT ST_IsEmpty(geom))
);

-- Agricultural fields
CREATE TABLE IF NOT EXISTS agro.agricultural_fields (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    district_id BIGINT NOT NULL
        REFERENCES agro.districts(id),
    osm_id BIGINT NOT NULL,
    osm_type TEXT NOT NULL,
    name TEXT,
    landuse TEXT NOT NULL,
    geom geometry(MultiPolygon, 4326) NOT NULL,

    UNIQUE (osm_type, osm_id),
    CHECK (ST_IsValid(geom)),
    CHECK (NOT ST_IsEmpty(geom))
);

-- Road network
CREATE TABLE IF NOT EXISTS agro.roads (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    district_id BIGINT NOT NULL
        REFERENCES agro.districts(id),
    osm_id BIGINT NOT NULL,
    osm_type TEXT NOT NULL,
    name TEXT,
    highway TEXT NOT NULL,
    surface TEXT,
    maxspeed TEXT,
    geom geometry(MultiLineString, 4326) NOT NULL,

    UNIQUE (osm_type, osm_id),
    CHECK (ST_IsValid(geom)),
    CHECK (NOT ST_IsEmpty(geom))
);

-- Rivers, streams and canals
CREATE TABLE IF NOT EXISTS agro.waterways (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    district_id BIGINT NOT NULL
        REFERENCES agro.districts(id),
    osm_id BIGINT NOT NULL,
    osm_type TEXT NOT NULL,
    name TEXT,
    waterway TEXT,
    geom geometry(MultiLineString, 4326) NOT NULL,

    UNIQUE (osm_type, osm_id),
    CHECK (ST_IsValid(geom)),
    CHECK (NOT ST_IsEmpty(geom))
);

-- Lakes, ponds and reservoirs
CREATE TABLE IF NOT EXISTS agro.water_bodies (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    district_id BIGINT NOT NULL
        REFERENCES agro.districts(id),
    osm_id BIGINT NOT NULL,
    osm_type TEXT NOT NULL,
    name TEXT,
    water_type TEXT,
    geom geometry(MultiPolygon, 4326) NOT NULL,

    UNIQUE (osm_type, osm_id),
    CHECK (ST_IsValid(geom)),
    CHECK (NOT ST_IsEmpty(geom))
);

-- Spatial indexes
CREATE INDEX IF NOT EXISTS idx_districts_geom
    ON agro.districts USING GIST (geom);

CREATE INDEX IF NOT EXISTS idx_fields_geom
    ON agro.agricultural_fields USING GIST (geom);

CREATE INDEX IF NOT EXISTS idx_roads_geom
    ON agro.roads USING GIST (geom);

CREATE INDEX IF NOT EXISTS idx_waterways_geom
    ON agro.waterways USING GIST (geom);

CREATE INDEX IF NOT EXISTS idx_water_bodies_geom
    ON agro.water_bodies USING GIST (geom);

-- Foreign key indexes
CREATE INDEX IF NOT EXISTS idx_fields_district
    ON agro.agricultural_fields (district_id);

CREATE INDEX IF NOT EXISTS idx_roads_district
    ON agro.roads (district_id);

CREATE INDEX IF NOT EXISTS idx_waterways_district
    ON agro.waterways (district_id);

CREATE INDEX IF NOT EXISTS idx_water_bodies_district
    ON agro.water_bodies (district_id);

COMMIT;
