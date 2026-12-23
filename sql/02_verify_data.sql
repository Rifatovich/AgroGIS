
SELECT 'districts' AS table_name,
       COUNT(*) AS object_count
FROM agro.districts

UNION ALL

SELECT 'agricultural_fields', COUNT(*)
FROM agro.agricultural_fields

UNION ALL

SELECT 'roads', COUNT(*)
FROM agro.roads

UNION ALL

SELECT 'waterways', COUNT(*)
FROM agro.waterways

UNION ALL

SELECT 'water_bodies', COUNT(*)
FROM agro.water_bodies;
