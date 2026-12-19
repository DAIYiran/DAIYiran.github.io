-- Q2_service_gap.sql
-- Additional question 2: Which districts are under-served relative to their population?
-- Facilities (all 8 types) per 10,000 residents vs the Hong Kong average;
-- flag districts below 75% of the average ("service gap") and the shortfall to reach the average.
WITH d AS (
    SELECT h.district_name, c.population, count(fd.id) AS n_facilities
    FROM hk_admin h
    JOIN census c ON c.district_name = h.district_name
    LEFT JOIN facility_district fd ON fd.district_name = h.district_name
    GROUP BY h.district_name, c.population
),
hk AS (SELECT sum(n_facilities) * 10000.0 / sum(population) AS avg_per_10k FROM d)
SELECT d.district_name,
       d.population,
       d.n_facilities,
       round(d.n_facilities * 10000.0 / d.population, 3)                   AS per_10k,
       round(hk.avg_per_10k, 3)                                            AS hk_avg_per_10k,
       round(d.n_facilities * 10000.0 / d.population / hk.avg_per_10k * 100, 1) AS pct_of_avg,
       (d.n_facilities * 10000.0 / d.population < 0.75 * hk.avg_per_10k)   AS service_gap,
       greatest(0, ceil(hk.avg_per_10k * d.population / 10000.0 - d.n_facilities))::int
                                                                           AS shortfall_to_avg
FROM d, hk
ORDER BY per_10k ASC;
