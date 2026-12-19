# Topographic Survey – Tai Tong Barbecue Area Site No. 1

Field survey from PolyU LSGI2375 Field Scheme: closed traverse (Bowditch, better than 1:7,500),
closed levelling loop (misclosure 0.006 m, tolerance 0.0079 m) and a radiation detail survey of 86 points.

## Files
| File | What it is |
|---|---|
| `taitong_detail_points.csv` | 86 detail points: ID, feature type, Northing, Easting (HK1980 Grid), reduced level (mPD) |
| `make_plan.py` | Runs QA checks, interpolates 0.1 m contours, draws the plan and writes the DXF |
| `topographic_plan.dxf` | CAD plan for AutoCAD: layers SPOT, TABLE, BBQ, TREE, CONTOUR, TEXT, QA_FLAG |
| `topographic_plan.pdf` / `.png` | Plotted plan |
| `qa_flags.csv` | Points that disagree with the rest of their feature and were left out of contouring |

## Run
```
pip install numpy scipy matplotlib ezdxf
python make_plan.py
```

## QA rule
Each table (ST) and barbecue pit (CT) was observed as a group of corner points. A point more than
5 m in plan, or 0.25 m in level, from the median of its own group is flagged for re-checking in the field.
