#!/usr/bin/env python3
"""
Generate setting-out planimetric check error bar chart for Tai Tong Survey Camp (Group 15).
Reads read-only data from ../../data/raw/survey-camp/setting_out_check_group15.csv,
writes processed summary to ../../data/processed/survey_camp_check_summary.csv,
and plots setting_out_errors.png with the 10 mm tolerance threshold.
"""

import csv
from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np


def main():
    here = Path(__file__).resolve().parent
    repo_root = here.parent.parent
    raw_csv = repo_root / "data" / "raw" / "survey-camp" / "setting_out_check_group15.csv"
    out_csv = repo_root / "data" / "processed" / "survey_camp_check_summary.csv"
    out_png = here / "setting_out_errors.png"

    rows = []
    with raw_csv.open(newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        for r in reader:
            dE = float(r["dE"])
            dN = float(r["dN"])
            d_plan = float(r["d_plan"])
            rows.append({
                "chainage": r["chainage"],
                "design_E": float(r["design_E"]),
                "design_N": float(r["design_N"]),
                "surveyed_E": float(r["surveyed_E"]),
                "surveyed_N": float(r["surveyed_N"]),
                "dE_mm": round(dE * 1000.0, 2),
                "dN_mm": round(dN * 1000.0, 2),
                "d_plan_mm": round(d_plan * 1000.0, 2),
                "within_10mm": "PASS" if d_plan <= 0.010 else "EXCEEDS (>10 mm)",
                "note": r.get("note", "").strip(),
            })

    out_csv.parent.mkdir(parents=True, exist_ok=True)
    with out_csv.open("w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)

    labels = [r["chainage"] for r in rows]
    vals_mm = [r["d_plan_mm"] for r in rows]
    colors = ["#0d7490" if v <= 10.0 else "#c2410c" for v in vals_mm]

    fig, ax = plt.subplots(figsize=(8.6, 4.6), dpi=160)
    x = np.arange(len(labels))
    bars = ax.bar(x, vals_mm, width=0.56, color=colors, edgecolor="#0f2942", linewidth=0.9, zorder=3)

    ax.axhline(10.0, color="#b91c1c", linestyle="--", linewidth=1.6, zorder=4, label="Tolerance limit (10.0 mm)")

    for bar, val in zip(bars, vals_mm):
        ax.text(
            bar.get_x() + bar.get_width() / 2.0,
            val + 0.35,
            f"{val:.1f} mm",
            ha="center",
            va="bottom",
            fontsize=9.5,
            fontweight="bold",
            color="#0f2942" if val <= 10.0 else "#b91c1c",
        )

    ax.set_xticks(x)
    ax.set_xticklabels(labels, fontsize=10, fontweight="bold", color="#0f2942")
    ax.set_ylabel("Planimetric Check Error ΔPlan (mm)", fontsize=10.5, fontweight="bold", color="#0f2942")
    ax.set_title(
        "Tai Tong Survey Camp (Group 15) — Road Curve Setting-out Independent Check",
        fontsize=11.5,
        fontweight="bold",
        color="#0f2942",
        pad=14,
    )
    ax.set_ylim(0, max(vals_mm) + 2.8)
    ax.grid(axis="y", linestyle=":", alpha=0.6, color="#94a3b8", zorder=0)
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

    from matplotlib.patches import Patch
    legend_handles = [
        Patch(facecolor="#0d7490", edgecolor="#0f2942", label="Within 10 mm tolerance (5 / 6 marks)"),
        Patch(facecolor="#c2410c", edgecolor="#0f2942", label="Exceeds 10 mm (CH00+32: 12.3 mm)"),
        plt.Line2D([0], [0], color="#b91c1c", linestyle="--", linewidth=1.6, label="10.0 mm tolerance line"),
    ]
    ax.legend(handles=legend_handles, loc="upper left", frameon=True, facecolor="#ffffff", edgecolor="#dce4ee", fontsize=8.8)

    fig.tight_layout()
    fig.savefig(out_png, dpi=160)
    plt.close(fig)

    passing = sum(1 for v in vals_mm if v <= 10.0)
    print(f"Generated {out_png} ({passing}/{len(vals_mm)} within 10 mm; max={max(vals_mm):.1f} mm)")


if __name__ == "__main__":
    main()
