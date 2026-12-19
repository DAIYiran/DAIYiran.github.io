# Ocean Park Hong Kong — Java GIS Spatial Query System

4-member group project for *Geomatics Algorithms and Programming* (April 2026).
Built in **Java (Maven + Swing GUI)** with a three-layer architecture (`data`, `model`/`query`, `ui`/`map`) over field-collected and OpenStreetMap POI datasets for Ocean Park's Waterfront (18 POIs) and Summit (16 POIs) zones.

## Supported Spatial Queries (`query/SpatialQuery.java`)

1. **Nearest Query** — Identifies the single closest facility (optional category filter) from a clicked map location.
2. **Top-N Query** — Returns the N closest facilities ranked by planar Euclidean distance.
3. **Buffer / Range Query** — Retrieves all facilities within a user-specified radius around the user point.
4. **Zone-Based Filtering** — Restricts map display and queries to either the **Waterfront** or **Summit** park zone.

## Build & Run (Maven)

```bash
cd data/raw/ocean-park/ocean-park-map
mvn -q compile
mvn exec:java -Dexec.mainClass="Main"
```

## Source Structure

```text
data/raw/ocean-park/ocean-park-map/
├── pom.xml
├── data/
│   ├── FinalWaterfront.csv   # 18 POIs
│   ├── FinalSummit.csv       # 16 POIs
│   ├── waterfront.png
│   └── summit.png
└── src/main/java/
    ├── Main.java
    ├── data/CSVLoader.java
    ├── model/POI.java
    ├── query/SpatialQuery.java
    ├── map/MapPanel.java
    └── ui/MainFrame.java
```
