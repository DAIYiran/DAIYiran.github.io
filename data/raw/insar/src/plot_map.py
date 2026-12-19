"""Render the Tulare Basin InSAR vertical velocity map as a PNG."""

from __future__ import annotations

import argparse
from math import cos, radians
from pathlib import Path

import matplotlib

matplotlib.use("Agg")

import matplotlib.patheffects as path_effects
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.colors import ListedColormap, Normalize, TwoSlopeNorm
from matplotlib.patches import Patch
from matplotlib.ticker import FuncFormatter, MultipleLocator
from rasterio.errors import RasterioIOError

from src.load_data import load_subsidence_raster


INK = "#223247"
MUTED = "#4f6175"
NO_DATA = "#b8c0c8"
TOWNS = (
    ("Corcoran", -119.560, 36.098, (-7, -8)),
    ("Tulare", -119.347, 36.208, (7, -8)),
    ("Visalia", -119.292, 36.330, (7, 7)),
    ("Hanford", -119.646, 36.328, (-7, 7)),
    ("Delano", -119.247, 35.769, (7, -8)),
)


def _velocity_colors():
    rdbu = plt.get_cmap("RdBu")
    original_norm = TwoSlopeNorm(vmin=-200, vcenter=0, vmax=25)
    norm = Normalize(vmin=original_norm.vmin, vmax=original_norm.vmax)
    # The negative range is eight times wider, so give each negative RdBu
    # entry eight slots and each positive entry one slot in the linear table.
    size = 9 * (rdbu.N // 2)
    positions = (np.arange(size) + 0.5) / size
    colors = rdbu(original_norm(norm.inverse(positions)))
    return ListedColormap(colors, name="RdBu_velocity").with_extremes(bad=NO_DATA), norm


def _draw_map(ax, raster):
    left, right, bottom, top = raster.extent
    longitude_scale = cos(radians((bottom + top) / 2))
    cmap, norm = _velocity_colors()
    image = ax.imshow(
        raster.mm_per_year, extent=raster.extent, origin="upper",
        interpolation="nearest", aspect=1 / longitude_scale, cmap=cmap,
        norm=norm,
    )
    ax.xaxis.set_major_locator(MultipleLocator(0.25))
    ax.yaxis.set_major_locator(MultipleLocator(0.25))
    ax.xaxis.set_major_formatter(FuncFormatter(lambda x, _: f"{abs(x):.2f}°W"))
    ax.yaxis.set_major_formatter(FuncFormatter(lambda y, _: f"{y:.2f}°N"))
    ax.grid(color="#687b8b", linewidth=0.55, alpha=0.27)
    ax.tick_params(labelsize=8, colors=MUTED, length=0, pad=5)
    for spine in ax.spines.values():
        spine.set_color("#c8d0d9")

    halo = [path_effects.withStroke(linewidth=2.8, foreground="white")]
    for name, lon, lat, offset in TOWNS:
        if left < lon < right and bottom < lat < top:
            ax.scatter(lon, lat, s=20, color=INK, edgecolor="white", linewidth=0.8, zorder=4)
            ax.annotate(
                name, (lon, lat), xytext=offset, textcoords="offset points",
                ha="left" if offset[0] > 0 else "right",
                va="bottom" if offset[1] > 0 else "top",
                fontsize=8.5, color=INK, weight="bold", path_effects=halo,
            )

    km_per_degree = radians(1) * 6371 * longitude_scale
    fraction = 20 / (km_per_degree * (right - left))
    if fraction < 0.88:
        ax.plot([0.06, 0.06 + fraction], [0.065, 0.065], transform=ax.transAxes,
                color=INK, linewidth=2, marker="|", markersize=7, path_effects=halo)
        ax.text(0.06 + fraction / 2, 0.083, "20 km", transform=ax.transAxes,
                ha="center", va="bottom", fontsize=8.5, color=INK, path_effects=halo)
    ax.annotate(
        "N", xy=(0.935, 0.945), xytext=(0.935, 0.855),
        xycoords="axes fraction", ha="center", va="top", color=INK,
        weight="bold", arrowprops={"arrowstyle": "-|>", "color": INK, "lw": 1.4},
        path_effects=halo,
    )
    return image


def _draw_distribution(ax, raster, image):
    values = raster.mm_per_year[np.isfinite(raster.mm_per_year)]
    ax.set_title("Velocity distribution", loc="left", fontsize=13, weight="bold", color=INK)
    if values.size:
        counts, edges = np.histogram(values, bins=62)
        centres = (edges[:-1] + edges[1:]) / 2
        ax.bar(centres, 100 * counts / values.size, width=np.diff(edges),
               color=image.cmap(image.norm(centres)), zorder=3)
        ax.axvline(0, color=INK, linewidth=1, linestyle=":", label="Zero", zorder=4)
        ax.axvline(raster.summary["mm_per_year"]["mean"], color=INK,
                   linewidth=1.2, linestyle="--", label="Mean", zorder=4)
        ax.legend(loc="upper left", frameon=False, ncol=2, fontsize=8)
    else:
        ax.text(0.5, 0.5, "No valid pixels", transform=ax.transAxes, ha="center")
    ax.set_xlabel("Velocity (mm/yr)", fontsize=9, color=MUTED)
    ax.set_ylabel("Valid pixels (%)", fontsize=9, color=MUTED)
    ax.tick_params(labelsize=8, colors=MUTED, length=0)
    ax.grid(axis="y", color="#eef0f3")
    ax.set_ylim(bottom=0)
    ax.spines[:].set_visible(False)


def _draw_summary(ax, summary):
    ax.set_facecolor("#f3f5f8")
    ax.set_xticks([])
    ax.set_yticks([])
    ax.spines[:].set_visible(False)
    ax.text(0.055, 0.84, "Observation summary", fontsize=12, weight="bold", color=INK)
    rates = summary["mm_per_year"]
    rows = (
        ("Observation period", "Jun 2015–Apr 2026"),
        ("Max. cumulative subsidence", _measurement(summary["metres"]["min"], "m")),
        ("Peak annual subsidence", _measurement(rates["min"], "mm/yr", decimals=0)),
        ("Mean vertical velocity", _measurement(rates["mean"], "mm/yr", decimals=0)),
    )
    for y, (label, value) in zip((0.64, 0.47, 0.30, 0.13), rows):
        ax.text(0.055, y, label, fontsize=9, color=MUTED)
        ax.text(0.945, y, value, ha="right", fontsize=9, weight="bold", color=INK)


def _measurement(value, unit, decimals=2):
    return "—" if value is None else f"{value:.{decimals}f} {unit}".replace("-", "−")


def plot_subsidence_map(input_path: str | Path, output_path: str | Path) -> Path:
    """Load the Tulare Basin GeoTIFF and save a portfolio-ready map."""
    raster = load_subsidence_raster(input_path)
    if raster.crs is None or raster.crs.to_epsg() != 4326:
        raise ValueError("Expected a WGS 84 longitude/latitude raster (EPSG:4326).")
    output_path = Path(output_path)
    output_path.parent.mkdir(parents=True, exist_ok=True)

    fig = plt.figure(figsize=(12, 7.2), dpi=200, facecolor="white")
    try:
        fig.text(0.08, 0.925, "Ground Subsidence in the Tulare Basin",
                 color=INK, fontsize=25, weight="bold")
        fig.text(0.08, 0.882, "Central Valley, California  |  Sentinel-1A InSAR",
                 color=MUTED, fontsize=11)
        image = _draw_map(fig.add_axes((0.08, 0.205, 0.50, 0.63)), raster)
        valid_min = raster.summary["mm_per_year"]["min"]
        valid_max = raster.summary["mm_per_year"]["max"]
        below = valid_min is not None and valid_min < image.norm.vmin
        above = valid_max is not None and valid_max > image.norm.vmax
        extend = "both" if below and above else "min" if below else "max" if above else "neither"
        colorbar = fig.colorbar(
            image, cax=fig.add_axes((0.15, 0.147, 0.36, 0.022)),
            orientation="horizontal", ticks=[-200, -150, -100, -50, 0, 25],
            extend=extend,
        )
        colorbar.set_label("Mean Vertical Velocity (mm/yr)", color=INK, fontsize=9)
        colorbar.ax.tick_params(labelsize=8, length=3, colors=MUTED)
        colorbar.outline.set_visible(False)
        colorbar.ax.legend(
            handles=[Patch(facecolor=NO_DATA, label="No data")],
            loc="center left", bbox_to_anchor=(1.07, 0.5),
            frameon=False, fontsize=8, labelcolor=MUTED,
        )

        _draw_distribution(fig.add_axes((0.64, 0.55, 0.29, 0.26)), raster, image)
        _draw_summary(fig.add_axes((0.615, 0.205, 0.325, 0.22)), raster.summary)
        fig.text(0.08, 0.048,
                 "Source: California DWR / TRE ALTAMIRA Sentinel-1A InSAR (2015–2026)",
                 fontsize=8.5, color=MUTED)
        fig.savefig(output_path, format="png")
    finally:
        plt.close(fig)
    return output_path


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, type=Path, help="Input GeoTIFF path")
    parser.add_argument("--output", required=True, type=Path, help="Output PNG path")
    args = parser.parse_args()
    try:
        output_path = plot_subsidence_map(args.input, args.output)
    except (RasterioIOError, OSError, ValueError) as exc:
        parser.error(str(exc))
    print(f"Saved {output_path}")


if __name__ == "__main__":
    main()
