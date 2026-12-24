\set ON_ERROR_STOP on
\timing on

-- =====================================================
-- AgroGIS
-- Геопространственные базы данных
-- Демонстрационные пространственные запросы
-- Территория: Динской район Краснодарского края
-- =====================================================

\echo ''
\echo '[1/7] Fields by district'
-- 1. Количество полей по району и типу землепользования.
-- Демонстрация JOIN, GROUP BY и агрегатных функций.

SELECT
    d.name AS district_name,
    f.landuse,
    COUNT(*) AS field_count
FROM agro.agricultural_fields f
JOIN agro.districts d
    ON f.district_id = d.id
GROUP BY d.name, f.landuse
ORDER BY field_count DESC;

\echo ''
\echo '[2/7] Field area statistics'
-- 2. Статистика площадей сельскохозяйственных полей.
-- EPSG:32637 используется для расчётов в метрах.
-- Деление на 10000 переводит квадратные метры в гектары.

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
    ROUND(MAX(area_ha)::numeric, 2) AS max_area_ha
FROM field_areas;

\echo ''
\echo '[3/7] Fields within 500 m of water'
-- 3. Поиск полей в пределах 500 метров от воды.
-- ST_DWithin проверяет пространственную близость.
-- EXISTS исключает повторный подсчёт одного поля.

SELECT
    COUNT(*) AS field_count
FROM agro.agricultural_fields f
WHERE EXISTS (
    SELECT 1
    FROM agro.waterways w
    WHERE ST_DWithin(
        ST_Transform(f.geom, 32637),
        ST_Transform(w.geom, 32637),
        500
    )
)
OR EXISTS (
    SELECT 1
    FROM agro.water_bodies b
    WHERE ST_DWithin(
        ST_Transform(f.geom, 32637),
        ST_Transform(b.geom, 32637),
        500
    )
);

\echo ''
\echo '[4/7] Nearest roads'
-- 4. Определение ближайшей дороги для каждого поля.
-- LATERAL выполняет поиск для конкретного поля.
-- Оператор <-> используется для поиска ближайшей геометрии.
-- ST_Distance вычисляет расстояние в метрах.

SELECT
    f.id AS field_id,
    r.road_id,
    r.road_name,
    ROUND(r.distance_m::numeric, 2) AS distance_m
FROM agro.agricultural_fields f
CROSS JOIN LATERAL (
    SELECT
        r.id AS road_id,
        r.name AS road_name,
        ST_Distance(
            ST_Transform(f.geom, 32637),
            ST_Transform(r.geom, 32637)
        ) AS distance_m
    FROM agro.roads r
    ORDER BY
        ST_Transform(r.geom, 32637)
        <-> ST_Transform(f.geom, 32637)
    LIMIT 1
) r
ORDER BY f.id
LIMIT 10;

\echo ''
\echo '[5/7] Water buffer intersection (100 m)'
-- 5. Анализ пересечения полей с водной буферной зоной.
-- ST_Buffer создаёт зону шириной 100 метров.
-- ST_Union объединяет буферные геометрии.
-- ST_Intersects проверяет наличие пересечения.
-- ST_Intersection возвращает геометрию пересечения.

WITH water_geometries AS (
    SELECT ST_Transform(geom, 32637) AS geom
    FROM agro.waterways

    UNION ALL

    SELECT ST_Transform(geom, 32637) AS geom
    FROM agro.water_bodies
),
water_buffer AS (
    SELECT ST_Union(ST_Buffer(geom, 100)) AS geom
    FROM water_geometries
),
intersections AS (
    SELECT
        f.id AS field_id,
        ST_Area(
            ST_Intersection(
                ST_Transform(f.geom, 32637),
                b.geom
            )
        ) / 10000.0 AS affected_area_ha
    FROM agro.agricultural_fields f
    JOIN water_buffer b
        ON ST_Intersects(
            ST_Transform(f.geom, 32637),
            b.geom
        )
)
SELECT
    COUNT(*) AS affected_field_count,
    ROUND(
        SUM(affected_area_ha)::numeric, 2
    ) AS affected_area_ha
FROM intersections
WHERE affected_area_ha > 0;

\echo ''
\echo '[6/7] Field suitability analysis'
-- 6. Комплексная оценка сельскохозяйственных полей.
-- Используется материализованное представление.
-- Критерии являются учебными, а не нормативными.

SELECT
    COUNT(*) AS suitable_field_count,
    ROUND(SUM(area_ha)::numeric, 2) AS total_area_ha,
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
    ) AS suitable_percent
FROM agro.mv_field_analysis
WHERE area_ha >= 50
  AND road_distance_m <= 500
  AND water_distance_m <= 500;

\echo ''
\echo '[7/7] Spatial index performance'
-- 7. Анализ производительности пространственного запроса.
-- EXPLAIN ANALYZE показывает фактический план выполнения.
-- BUFFERS показывает статистику обращения к буферам БД.

EXPLAIN (ANALYZE, BUFFERS)
SELECT id
FROM agro.agricultural_fields
WHERE ST_Intersects(
    geom,
    ST_MakeEnvelope(
        39.10, 45.10,
        39.30, 45.30,
        4326
    )
);
