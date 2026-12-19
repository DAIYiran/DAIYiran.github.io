# Additional questions – how to use

Prerequisite: database `hk_sports` built with `SQL_Implementation/01` and `02`
(tables `hk_admin`, `census`, `facilities`, view `facility_district`).

| File | Question | Output |
|---|---|---|
| `Q1_facility_diversity.sql` | For each district, how many of the 8 facility types are present and which are missing? | district, n_types_present, n_facilities, missing_types (sorted, least diverse first) |
| `Q2_service_gap.sql` | Which districts are under-served relative to population? | facilities per 10,000 residents vs HK average, % of average, `service_gap` = below 75 % of average, `shortfall_to_avg` = facilities needed to reach the average |

How to run
- pgAdmin: right-click `hk_sports` → Query Tool → open the file → F5.
- Terminal: `psql -d hk_sports -f SQL_Additional/Q1_facility_diversity.sql`
  (add `--csv > results/Q1_facility_diversity.csv` to save a CSV).

Adjusting
- Q1: edit the `all_types` list to restrict the set of types considered.
- Q2: change `0.75` to use another gap threshold; add
  `WHERE fd.facility_type = '...'` inside CTE `d` (in the LEFT JOIN condition) to study one type.

Notes: districts come from the spatial join (ST_Contains, nearest-district fallback for 2 coastal points);
every facility counts as 1 regardless of size or number of courts; population = 2016 Population By-census.
