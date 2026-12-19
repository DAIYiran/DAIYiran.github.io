-- 03_Q1_nearest_sports_ground.sql
-- Q1: Given a location (lat/lng), find the nearest facility of a given type and its information.
-- Location: PolyU main campus, Hung Hom (lat 22.3045, lng 114.1797). Type: Sports Ground.
-- To try another point/type, edit the two places marked <-- (no psql variables, works in pgAdmin).
SELECT f.facility_type,
       f.name,
       fd.district_name AS district,
       f.address,
       round(ST_Distance(f.geom::geography,
             ST_SetSRID(ST_MakePoint(114.1797, 22.3045), 4326)::geography)::numeric, 0) AS distance_m
FROM facilities f
LEFT JOIN facility_district fd ON fd.id = f.id
WHERE f.facility_type = 'Sports Ground'                               -- <-- facility type
ORDER BY f.geom <-> ST_SetSRID(ST_MakePoint(114.1797, 22.3045), 4326)  -- <-- lng, lat (KNN index search)
LIMIT 1;
