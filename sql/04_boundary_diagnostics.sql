
WITH features AS (
    SELECT 'agricultural_fields' AS layer,
           id, osm_id, district_id, geom
    FROM agro.agricultural_fields

    UNION ALL

    SELECT 'roads', id, osm_id, district_id, geom
    FROM agro.roads

    UNION ALL

    SELECT 'waterways', id, osm_id, district_id, geom
    FROM agro.waterways

    UNION ALL

    SELECT 'water_bodies', id, osm_id, district_id, geom
    FROM agro.water_bodies
),
projected AS (
    SELECT
        f.layer,
        f.id,
        f.osm_id,
        ST_CoveredBy(f.geom, d.geom) AS covered_original,
        ST_Transform(f.geom, 32637) AS geom,
        ST_Transform(d.geom, 32637) AS boundary
    FROM features f
    JOIN agro.districts d
        ON f.district_id = d.id
)
SELECT
    layer,
    id,
    osm_id,
    covered_original,
    ROUND(
        ST_Area(
            ST_Difference(geom, boundary)
        )::numeric, 6
    ) AS outside_area_m2,
    ROUND(
        ST_Length(
            ST_CollectionExtract(
                ST_Difference(geom, boundary), 2
            )
        )::numeric, 6
    ) AS outside_length_m,
    ST_CoveredBy(
        geom, ST_Buffer(boundary, 1)
    ) AS within_1m,
    ST_CoveredBy(
        geom, ST_Buffer(boundary, 5)
    ) AS within_5m
FROM projected
WHERE NOT ST_CoveredBy(
    geom, ST_Buffer(boundary, 0.1)
)
ORDER BY layer, id;
