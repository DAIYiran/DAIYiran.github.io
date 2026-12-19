-- Q1_facility_diversity.sql
-- Additional question 1: How diverse is each district's provision?
-- For every district: how many of the 8 facility types are present, and which types are missing.
WITH all_types(facility_type) AS (
    VALUES ('Badminton Court'),('Basketball Court'),('Tennis Court'),('Country Park'),
           ('Fitness Room'),('Park'),('Sports Ground'),('Swimming Pool')
),
cnt AS (                                      -- facilities per district and type
    SELECT district_name, facility_type, count(*) AS n
    FROM facility_district GROUP BY district_name, facility_type
),
grid AS (                                     -- every district x every type (0 if none)
    SELECT h.district_name, t.facility_type, coalesce(cnt.n, 0) AS n
    FROM hk_admin h CROSS JOIN all_types t
    LEFT JOIN cnt ON cnt.district_name = h.district_name
                 AND cnt.facility_type = t.facility_type
)
SELECT district_name,
       count(*) FILTER (WHERE n > 0)                                   AS n_types_present,
       sum(n)                                                          AS n_facilities,
       coalesce(string_agg(facility_type, ', ' ORDER BY facility_type)
                FILTER (WHERE n = 0), '-')                             AS missing_types
FROM grid
GROUP BY district_name
ORDER BY n_types_present ASC, district_name;
