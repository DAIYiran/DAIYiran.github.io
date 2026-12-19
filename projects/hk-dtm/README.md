# DTM Interpolation on Real Survey Data (Tai Tong)

Course: LSGI3242A Digital Terrain Modelling (grade A-), Lab 3.

In Lab 3 I implemented two interpolation methods in MATLAB (`Lab3_original.m`) and tested them on 100 random points (`lab3_original_output.jpg`):

1. A 2nd-order polynomial trend surface solved by least squares
2. Inverse-distance weighting (5 nearest points, weight 1/d²)

Here the same two methods run on my own field data: the Tai Tong detail survey from LSGI2375 Field Scheme (see `../taitong/`). Tree points and the 3 QA-flagged points are excluded, so 80 points are used.

Accuracy is checked by **leave-one-out cross-validation**: each point is removed in turn, predicted from the other 79, and compared with its surveyed level.

| Method | LOOCV RMSE | Max abs. error |
|---|---|---|
| 2nd-order polynomial | 0.083 m | 0.312 m |
| IDW (k = 5, p = 2) | 0.111 m | 0.554 m |

The platform is a gently sloping, near-planar surface, so the smooth polynomial predicts better. IDW honours every point and creates "bull's-eye" artefacts around isolated values, such as near CT9, where two points were already flagged in QA.

Run: `python3 dtm_compare.py` (numpy, scipy, matplotlib). Outputs: `dtm_compare.png`, `cv_residuals.csv`, `summary.json`.
