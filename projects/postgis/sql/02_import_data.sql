-- 02_import_data.sql
-- Run with psql FROM INSIDE the shared_data folder (uses \copy with relative paths):
--   cd ~/Desktop/hk_sports/shared_data
--   psql -d hk_sports -f ../SQL_Implementation/02_import_data.sql
-- Prerequisite: hk_admin_raw imported from shapefile/HKDistrict18.shp (SRID 4326), see README.

\set ON_ERROR_STOP on

-- 1) hk_admin from the shapefile table.
--    Name rule: upper-case English, '&' written as 'AND' (CENTRAL & WESTERN -> CENTRAL AND WESTERN).
--    ST_MakeValid repairs 2 invalid polygons in the source (ISLANDS, SHA TIN).
INSERT INTO hk_admin (district_name, district_name_tc, geom)
SELECT upper(trim(regexp_replace(ename, '\s*&\s*', ' AND ', 'g'))),
       cname,
       ST_Multi(ST_CollectionExtract(ST_MakeValid(geom), 3))
FROM hk_admin_raw;

-- 2) census (2016 Population By-census, district_name already in the same format)
\copy census (district_name, population, pct) FROM 'census.csv' WITH (FORMAT csv, HEADER true)

-- 3) facilities: load the cleaned CSV, then build the point geometry from lon/lat
\copy facilities_raw (id, name, facility_type, district, address, lon, lat) FROM 'facilities_all.csv' WITH (FORMAT csv, HEADER true)

INSERT INTO facilities (id, name, facility_type, address, geom)
SELECT id, name, facility_type, NULLIF(address, ''),
       ST_SetSRID(ST_MakePoint(lon, lat), 4326)
FROM facilities_raw;

-- 4) Spatial join view: which district each facility falls in.
--    Rule: the district polygon that CONTAINS the point (ST_Contains); if a point lies just
--    outside every polygon (coastal/reclaimed land, simplified shoreline), take the nearest
--    district instead. QA4 in 07_qa_checks.sql lists those cases (2 parks, <= 11 m off).
CREATE OR REPLACE VIEW facility_district AS
SELECT f.id, f.name, f.facility_type, f.address,
       coalesce(c.district_name, n.district_name)                       AS district_name,
       CASE WHEN c.district_name IS NOT NULL THEN 'contains' ELSE 'nearest' END AS assign_method,
       f.geom
FROM facilities f
LEFT JOIN LATERAL (                     -- point-in-polygon (uses the GIST index)
    SELECT h.district_name FROM hk_admin h
    WHERE ST_Contains(h.geom, f.geom) LIMIT 1
) c ON true
LEFT JOIN LATERAL (                     -- fallback only when no polygon contains the point
    SELECT h.district_name FROM hk_admin h
    WHERE c.district_name IS NULL
    ORDER BY h.geom <-> f.geom LIMIT 1
) n ON true;

ANALYZE hk_admin; ANALYZE census; ANALYZE facilities;

SELECT 'hk_admin' AS table_name, count(*) AS n_rows FROM hk_admin
UNION ALL SELECT 'census', count(*) FROM census
UNION ALL SELECT 'facilities', count(*) FROM facilities
UNION ALL SELECT 'facility_district (view)', count(*) FROM facility_district;
