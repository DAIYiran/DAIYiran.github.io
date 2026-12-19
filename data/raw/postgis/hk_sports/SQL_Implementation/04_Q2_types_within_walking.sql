-- 04_Q2_types_within_walking.sql
-- Q2: Given a location, how many TYPES of sports/outdoor facilities are within walking distance?
-- Location: PolyU (lat 22.3045, lng 114.1797). Walking distance assumed = 1 km (~12-15 min walk).
-- Distances use geography (metres on the WGS84 ellipsoid).
WITH p AS (SELECT ST_SetSRID(ST_MakePoint(114.1797, 22.3045), 4326)::geography AS g),   -- <-- lng, lat
near AS (
    SELECT f.facility_type, f.name,
           ST_Distance(f.geom::geography, p.g) AS d
    FROM facilities f, p
    WHERE ST_DWithin(f.geom::geography, p.g, 1000)                                       -- <-- radius (m)
),
per_type AS (
    SELECT facility_type, count(*) AS n, round(min(d)::numeric, 0) AS nearest_m
    FROM near GROUP BY facility_type
)
SELECT (SELECT count(*) FROM per_type)                         AS n_types_within_1km,
       (SELECT sum(n) FROM per_type)                           AS n_facilities_within_1km,
       string_agg(facility_type || ' (' || n || ', nearest ' || nearest_m || ' m)', '; '
                  ORDER BY nearest_m)                          AS types_detail
FROM per_type;
