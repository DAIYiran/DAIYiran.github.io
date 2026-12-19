-- 06_Q4_district_rank_per_capita.sql
-- Q4: For a given facility type, order districts by facilities per capita
--     (expressed per 100,000 residents, 2016 Population By-census). Type: Sports Ground.
SELECT h.district_name,
       c.population,
       count(fd.id) AS n_sports_grounds,
       round(count(fd.id) * 100000.0 / c.population, 3) AS per_100k_people,
       RANK() OVER (ORDER BY count(fd.id) * 1.0 / c.population DESC) AS rank
FROM hk_admin h
JOIN census c ON c.district_name = h.district_name
LEFT JOIN facility_district fd
       ON fd.district_name = h.district_name
      AND fd.facility_type = 'Sports Ground'          -- <-- facility type
GROUP BY h.district_name, c.population
ORDER BY per_100k_people DESC, h.district_name;
