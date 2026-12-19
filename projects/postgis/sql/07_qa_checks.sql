-- 07_qa_checks.sql  Data quality checks after 02 (run with psql or one block at a time in pgAdmin)

-- QA1 row counts (expect 18 / 18 / 774)
SELECT 'hk_admin' AS table_name, count(*) AS n_rows FROM hk_admin
UNION ALL SELECT 'census', count(*) FROM census
UNION ALL SELECT 'facilities', count(*) FROM facilities
UNION ALL SELECT 'facility_district (view)', count(*) FROM facility_district;

-- QA2 district names in census vs hk_admin that do not match (expect 0 rows)
SELECT 'census only' AS side, c.district_name FROM census c
  LEFT JOIN hk_admin h USING (district_name) WHERE h.district_name IS NULL
UNION ALL
SELECT 'hk_admin only', h.district_name FROM hk_admin h
  LEFT JOIN census c USING (district_name) WHERE c.district_name IS NULL;

-- QA3 facilities per type (expect 8 types)
SELECT facility_type, count(*) AS n FROM facilities GROUP BY facility_type ORDER BY n DESC;

-- QA4 facilities NOT inside any district polygon (the view assigns them to the nearest district)
SELECT f.id, f.facility_type, f.name,
       (SELECT h.district_name FROM hk_admin h ORDER BY h.geom <-> f.geom LIMIT 1) AS nearest_district,
       round((SELECT min(ST_Distance(h.geom::geography, f.geom::geography)) FROM hk_admin h)::numeric, 0) AS dist_m
FROM facilities f
WHERE NOT EXISTS (SELECT 1 FROM hk_admin h WHERE ST_Contains(h.geom, f.geom));

-- QA5 facilities whose source-CSV district differs from the spatially assigned district
SELECT r.facility_type, r.name, r.district AS csv_district, fd.district_name AS spatial_district
FROM facilities_raw r JOIN facility_district fd ON fd.id = r.id
WHERE r.district <> '' AND r.district IS NOT NULL AND r.district <> fd.district_name
ORDER BY 1, 2;

-- QA6 country parks: district assigned by spatial join (source CSV has no district field)
SELECT f.name, fd.district_name
FROM facilities f LEFT JOIN facility_district fd ON fd.id = f.id
WHERE f.facility_type = 'Country Park'
ORDER BY fd.district_name, f.name;
