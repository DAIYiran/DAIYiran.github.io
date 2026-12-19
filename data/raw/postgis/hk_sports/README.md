# HK Sports Facilities – LSGI3245 Final Project 数据包（组员 E）

PostgreSQL 18 + PostGIS 3.6，数据库名 `hk_sports`，坐标系统一为 WGS 84（SRID 4326）。

## 1. 文件夹结构

```
hk_sports/
├── README.md                       本说明
├── shared_data/                    清洗后的数据
│   ├── facilities_all.csv          8 类设施合并，774 行
│   ├── BadmintonCourts_clean.csv … SwimmingPools_clean.csv   按类型拆分的 8 个文件
│   └── census.csv                  2016 年中期人口统计，18 区
├── shapefile/                      老师给的 HKDistrict18（.shp .shx .dbf .prj .cpg）
├── SQL_Implementation/             建库 + 4 个必答查询（交作业用）
│   ├── 01_create_tables.sql        建 hk_admin / census / facilities（可重复运行）
│   ├── 02_import_data.sql          导入数据、生成 geometry、建空间连接视图（psql 运行）
│   ├── 03_Q1_nearest_sports_ground.sql
│   ├── 04_Q2_types_within_walking.sql
│   ├── 05_Q3_district_rank_by_count.sql
│   ├── 06_Q4_district_rank_per_capita.sql
│   └── 07_qa_checks.sql            导入后的数据核查
├── SQL_Additional/                 2 个自拟题（交作业用）
│   ├── Q1_facility_diversity.sql
│   ├── Q2_service_gap.sql
│   └── README_usage.md             自拟题使用说明（英文，交作业用）
└── results/                        每个查询的结果 CSV（做 PPT / 图表用）
```

## 2. 统一命名规则（全组一致）

- 表名：`hk_admin`、`census`、`facilities`；视图 `facility_district`（每个设施所在区）。
- `facility_type` 只用这 8 个值（建表时用 CHECK 锁死）：
  `Badminton Court` / `Basketball Court` / `Tennis Court` / `Country Park` / `Fitness Room` / `Park` / `Sports Ground` / `Swimming Pool`
- 区名：全大写英文，用 `AND` 不用 `&`，例如 `CENTRAL AND WESTERN`、`SHA TIN`。
  `census.district_name` 是外键，引用 `hk_admin.district_name`，拼写不一致导入时会直接报错。
- 坐标：经度 `lon`、纬度 `lat`，SRID 4326；距离一律转 `geography` 计算，单位米。

## 3. 数据库结构（画 schema 图用）

| 表 | 主键 | 字段 | 外键 |
|---|---|---|---|
| hk_admin | district_name | district_name_tc, geom (MultiPolygon, 4326) | – |
| census | district_name | population, pct | district_name → hk_admin.district_name |
| facilities | id | name, facility_type (CHECK 8 类), address, geom (Point, 4326) | – |

- facilities 和 hk_admin 之间是**空间关系**（ST_Contains），不是外键；由视图 `facility_district` 实现。
- `hk_admin_raw`：shp2pgsql 导入的原始 shapefile 表；`facilities_raw`：CSV 暂存表（保留原 CSV 的区名，只用于核查）。

## 4. 运行顺序（Mac 终端）

```bash
export PATH=/Applications/Postgres.app/Contents/Versions/latest/bin:$PATH
cd ~/Desktop/hk_sports
# (仅第一次) createdb hk_sports
# (仅第一次) shp2pgsql -s 4326 -I -W UTF-8 shapefile/HKDistrict18.shp hk_admin_raw | psql -d hk_sports
psql -d hk_sports -f SQL_Implementation/01_create_tables.sql
cd shared_data && psql -d hk_sports -f ../SQL_Implementation/02_import_data.sql && cd ..
psql -d hk_sports -f SQL_Implementation/07_qa_checks.sql
```

之后 03–06 和 SQL_Additional 里的两个文件可以在 pgAdmin（右键 hk_sports → Query Tool → 打开文件 → F5）里运行并截图，
也可以用 `psql -d hk_sports --csv -f 文件 > results/文件名.csv` 导出结果。
除了 02（用 `\copy`，必须用 psql 运行），其他文件都不含 psql 变量，在 pgAdmin 里能直接跑。
出错要重来：从 01 重新开始即可（会删掉重建三张表），shapefile 不用重新导入。

改查询参数：03/04 里的坐标写的是理工大学（lat 22.3045, lng 114.1797），05/06 的设施类型是 `Sports Ground`，
都在行尾标了 `<--`，改那里就行。

## 5. 数据清洗记录

| 步骤 | 处理 |
|---|---|
| 删列 | 删除中文列（NAME_TC 等）和与分析无关的列（OBJECTID、FACILITIES_EN、DETAILS_EN、OPENING_HOURS、TELEPHONE、NO_OF_COURTS、LASTUPDATE） |
| 统一列 | 8 个文件统一为 `name, facility_type, district, address, lon, lat`，合并后加 `id` |
| 非标准区名 | 3 处写的是地名而不是区议会分区，已改正：`LEI YUE MUN`→`KWUN TONG`（Lei Yue Mun Basketball Court）；`TSEUNG KWAN O`→`SAI KUNG`（Hong Kong Velodrome）；`FANLING`→`NORTH`（Yat Ming Road Park、Hung Leng Children's Playground） |
| 重复记录 | 公园表 `Wan Chai Gap Park` 有两条，删掉一条（公园 124→123，总数 775→774） |
| 缺区字段 | 郊野公园 CSV 没有区和地址字段，区由 shapefile 空间连接（ST_Contains）确定 |
| 坐标 | 全部记录都有经纬度且在香港范围内；导入时用 `ST_SetSRID(ST_MakePoint(lon, lat), 4326)` 生成点 |
| 区界 | shapefile 里 ISLANDS、SHA TIN 两个多边形无效（自相交），导入 hk_admin 时用 `ST_MakeValid` 修复；`CENTRAL & WESTERN` 改写为 `CENTRAL AND WESTERN` |
| 人口 | 按作业说明建议，census 采用 **2016 年中期人口统计**（表 3.19，按区议会分区划分的人口）的陆上人口（18 区合计 7,335,384，不含水上人口 1,201；全港 7,336,585）；`pct` = 该区人口 / 18 区合计 × 100 |
| 落在区界外 | 2 个公园点（Tsing Bik Sitting-out Area、East Coast Park (Phase 1)）在海岸线上、刚好不在任何多边形内（≤ 11 m），视图里归到最近的区 |
| 区名不一致 | 空间连接结果与原 CSV 区名有 4 条不同：Victoria Park（篮球场、网球场、游泳池）和 East Coast Park 在 CSV 写 WAN CHAI，但坐标落在 shapefile 的 EASTERN 区界内。查询以空间结果为准 |

## 6. 局限

- 每个设施按 1 个计数，不考虑规模（场地数量、面积），一个体育馆在不同类型里会重复出现（如 North District Sports Ground 同时出现在篮球场、网球场、运动场）。
- 郊野公园只用一个代表点，实际面积往往跨越多个区，点落在哪个区就算哪个区。
- 篮球场占总数约 40%，"每万人设施总数"会被篮球场主导。
- 距离是直线距离（geography），不是实际步行路网距离；步行范围假设为 1 km。
- 人口是 2016 年中期人口统计数据，设施数据是 2026 年下载的 CSDI 数据，年份不完全一致。
- 结果只反映 LCSD/AFCD 的公共设施，不含私人会所、学校设施。
