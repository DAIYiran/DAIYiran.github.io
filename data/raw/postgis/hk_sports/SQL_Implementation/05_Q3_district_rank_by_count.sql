-- 05_Q3_district_rank_by_count.sql
-- Q3: For a given facility type, order the 18 districts by the number of such facilities.
-- Type: Sports Ground. District is decided spatially (ST_Contains via view facility_district).
-- LEFT JOIN keeps districts with zero facilities.
SELECT h.district_name,
       count(fd.id) AS n_sports_grounds,
       RANK() OVER (ORDER BY count(fd.id) DESC) AS rank
FROM hk_admin h
LEFT JOIN facility_district fd
       ON fd.district_name = h.district_name
      AND fd.facility_type = 'Sports Ground'          -- <-- facility type
GROUP BY h.district_name
ORDER BY n_sports_grounds DESC, h.district_name;
