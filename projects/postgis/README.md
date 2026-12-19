# Hong Kong Sports Facilities — PostGIS Spatial Database (`hk_sports`)

LSGI3245 Spatial Database Systems Final Project (5-member group; Member E: DAI Yiran).
Built on **PostgreSQL 18 + PostGIS 3.6**, standardised to **WGS 84 (EPSG:4326)** with geodesic distance computation via `geography`.

## Contents

- `sql/01_create_tables.sql` — Creates `hk_admin`, `census`, and `facilities` with primary/foreign keys and a `CHECK` constraint enforcing 8 canonical facility types.
- `sql/02_import_data.sql` — Loads cleaned CSVs, constructs `ST_SetSRID(ST_MakePoint(lon, lat), 4326)` geometries, repairs invalid district polygons with `ST_MakeValid`, and builds the `facility_district` spatial join view.
- `sql/03_Q1_nearest_sports_ground.sql` – `06_Q4_district_rank_per_capita.sql` — Core spatial queries (nearest sports ground, walking-range facility diversity, district counts and per-capita ranks).
- `sql/07_qa_checks.sql` — Automated row-count, geometry validity, shoreline snapping, and CSV-vs-spatial district consistency checks (**774 records**).
- `sql/Q1_facility_diversity.sql`, `sql/Q2_service_gap.sql` — Additional equity and service-gap queries.
- `results/*.csv` — Exported query outputs.

## Build From Scratch

Run from the repository root with PostgreSQL and PostGIS installed:

```bash
createdb hk_sports
psql -d hk_sports -c "CREATE EXTENSION IF NOT EXISTS postgis;"

# 1. Load 18 Hong Kong district boundaries
shp2pgsql -s 4326 -I -W UTF-8 data/raw/postgis/hk_sports/shapefile/HKDistrict18.shp hk_admin_raw | psql -d hk_sports

# 2. Create tables & constraints
psql -d hk_sports -f projects/postgis/sql/01_create_tables.sql

# 3. Import cleaned CSVs and build facility_district spatial view
(cd data/raw/postgis/hk_sports/shared_data && psql -d hk_sports -f ../../../../projects/postgis/sql/02_import_data.sql)

# 4. Run QA checks (verifies 18 districts, 18 census rows, 774 facilities)
psql -d hk_sports -f projects/postgis/sql/07_qa_checks.sql
```
