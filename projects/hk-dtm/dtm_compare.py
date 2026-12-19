"""Compare two DTM interpolation methods from LSGI3242A Lab 3 on real survey data.

Methods (same as Lab3.m):
  1. 2nd-order polynomial trend surface, least squares: z = a0 + a1x + a2y + a3xy + a4x^2 + a5y^2
  2. Inverse-distance weighting, k = 5 nearest points, weight = 1/d^2
Data: Tai Tong detail survey (LSGI2375), QA-flagged points and trees removed.
Accuracy: leave-one-out cross-validation RMSE.
Run:  python3 dtm_compare.py
"""
import csv, math
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = Path(__file__).parent
SRC = HERE.parent / "taitong" / "taitong_detail_points.csv"
FLAGS = HERE.parent / "taitong" / "qa_flags.csv"

flagged = {r["id"] for r in csv.DictReader(open(FLAGS))}
pts = [r for r in csv.DictReader(open(SRC)) if r["type"].lower() != "tree" and r["id"] not in flagged]
E = np.array([float(r["E"]) for r in pts]); N = np.array([float(r["N"]) for r in pts]); Z = np.array([float(r["RL"]) for r in pts])
E0, N0 = E.min(), N.min()            # local origin keeps the normal equations well conditioned
x, y = E - E0, N - N0

def poly_fit(x, y, z):
    A = np.column_stack([np.ones_like(x), x, y, x * y, x**2, y**2])
    return np.linalg.lstsq(A, z, rcond=None)[0]

def poly_eval(a, x, y):
    return a[0] + a[1]*x + a[2]*y + a[3]*x*y + a[4]*x**2 + a[5]*y**2

def idw(xs, ys, zs, xq, yq, k=5):
    d2 = (xs - xq)**2 + (ys - yq)**2
    idx = np.argsort(d2)[:k]
    if d2[idx[0]] == 0:
        return zs[idx[0]]
    w = 1.0 / d2[idx]
    return np.sum(w * zs[idx]) / np.sum(w)

# leave-one-out cross-validation
res_poly, res_idw = [], []
for i in range(len(Z)):
    m = np.arange(len(Z)) != i
    a = poly_fit(x[m], y[m], Z[m])
    res_poly.append(poly_eval(a, x[i], y[i]) - Z[i])
    res_idw.append(idw(x[m], y[m], Z[m], x[i], y[i]) - Z[i])
res_poly, res_idw = np.array(res_poly), np.array(res_idw)
rmse = lambda r: float(np.sqrt(np.mean(r**2)))
summary = {
    "points_used": int(len(Z)),
    "rmse_poly_m": round(rmse(res_poly), 3), "rmse_idw_m": round(rmse(res_idw), 3),
    "max_abs_poly_m": round(float(np.abs(res_poly).max()), 3), "max_abs_idw_m": round(float(np.abs(res_idw).max()), 3),
}
print(summary)
with open(HERE / "cv_residuals.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["id", "E", "N", "RL", "res_poly_m", "res_idw_m"])
    for r, rp, ri in zip(pts, res_poly, res_idw):
        w.writerow([r["id"], r["E"], r["N"], r["RL"], round(rp, 4), round(ri, 4)])
import json; json.dump(summary, open(HERE / "summary.json", "w"), indent=2)

# surfaces on a 0.5 m grid, masked to the survey's convex hull
from matplotlib.path import Path as MPath
from scipy.spatial import ConvexHull
hull = MPath(np.column_stack([x, y])[ConvexHull(np.column_stack([x, y])).vertices])
gx, gy = np.meshgrid(np.arange(x.min(), x.max(), 0.5), np.arange(y.min(), y.max(), 0.5))
inside = hull.contains_points(np.column_stack([gx.ravel(), gy.ravel()])).reshape(gx.shape)
a = poly_fit(x, y, Z)
gp = poly_eval(a, gx, gy)
gi = np.array([idw(x, y, Z, xq, yq) for xq, yq in zip(gx.ravel(), gy.ravel())]).reshape(gx.shape)
for g in (gp, gi): g[~inside] = np.nan
dev = gp - gi

fig, ax = plt.subplots(2, 2, figsize=(13, 10), constrained_layout=True)
lv = np.arange(np.floor(Z.min()*10)/10, Z.max()+0.1, 0.1)
sc = ax[0,0].scatter(x, y, c=Z, cmap="terrain", s=30, edgecolor="k", lw=0.3); fig.colorbar(sc, ax=ax[0,0], label="RL (mPD)")
ax[0,0].set_title(f"Survey points (n = {len(Z)})")
for a_, g, t in ((ax[0,1], gp, "2nd-order polynomial (least squares)"), (ax[1,0], gi, "IDW, k = 5, power 2")):
    cf = a_.contourf(gx, gy, g, levels=lv, cmap="terrain"); a_.contour(gx, gy, g, levels=lv, colors="k", linewidths=0.3)
    a_.plot(x, y, "k.", ms=2); fig.colorbar(cf, ax=a_, label="RL (mPD)"); a_.set_title(t)
v = np.nanmax(np.abs(dev)); cf = ax[1,1].contourf(gx, gy, dev, levels=21, cmap="RdBu_r", vmin=-v, vmax=v)
fig.colorbar(cf, ax=ax[1,1], label="Polynomial − IDW (m)"); ax[1,1].set_title("Difference between surfaces")
for a_ in ax.ravel(): a_.set_aspect("equal"); a_.set_xlabel(f"E − {E0:.0f} (m)"); a_.set_ylabel(f"N − {N0:.0f} (m)")
fig.suptitle(f"DAI Yiran · Tai Tong DTM interpolation · LOOCV RMSE: polynomial {summary['rmse_poly_m']} m, IDW {summary['rmse_idw_m']} m", fontsize=14, weight="bold")
fig.savefig(HERE / "dtm_compare.png", dpi=130)
