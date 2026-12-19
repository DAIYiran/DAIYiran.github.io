"""Read cumulative vertical displacement in feet for 2015-06-13 to 2026-04-01."""

import argparse
import json
from dataclasses import dataclass
from os import PathLike
from typing import Optional, Union

import numpy as np
import rasterio
from rasterio.coords import BoundingBox
from rasterio.crs import CRS


FEET_TO_METRES = 0.3048
PERIOD_YEARS = 10.799
NODATA_FEET = -9999.0


@dataclass
class SubsidenceRaster:
    """Signed displacement arrays and spatial metadata for the first band."""

    feet: np.ndarray
    metres: np.ndarray
    mm_per_year: np.ndarray
    bounds: BoundingBox
    crs: Optional[CRS]
    summary: dict

    @property
    def extent(self) -> tuple[float, float, float, float]:
        """Return (left, right, bottom, top) for plotting with imshow."""
        left, bottom, right, top = self.bounds
        return left, right, bottom, top

    @property
    def shape(self) -> tuple[int, int]:
        """Return (rows, columns)."""
        return self.feet.shape


def _statistics(values: np.ndarray) -> dict[str, Optional[float]]:
    if values.size == 0:
        return {"min": None, "max": None, "mean": None}
    return {
        "min": float(values.min()),
        "max": float(values.max()),
        "mean": float(values.mean()),
    }


def load_subsidence_raster(path: Union[str, PathLike]) -> SubsidenceRaster:
    """Read band 1, retaining signed values and replacing invalid pixels with NaN."""
    with rasterio.open(path) as dataset:
        band = dataset.read(1, masked=True)
        feet = band.astype(np.float64).filled(np.nan)
        bounds = dataset.bounds
        crs = dataset.crs

    valid = np.isfinite(feet) & (feet != NODATA_FEET)
    feet[~valid] = np.nan
    metres = feet * FEET_TO_METRES
    mm_per_year = metres * 1000 / PERIOD_YEARS
    summary = {
        "valid_pixels": int(np.count_nonzero(valid)),
        "total_pixels": feet.size,
        "period_years": PERIOD_YEARS,
        "feet": _statistics(feet[valid]),
        "metres": _statistics(metres[valid]),
        "mm_per_year": _statistics(mm_per_year[valid]),
    }
    return SubsidenceRaster(feet, metres, mm_per_year, bounds, crs, summary)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", required=True, help="Input GeoTIFF path")
    parser.add_argument("--summary", dest="format", action="store_const", const="text",
                        default="text", help="Print raster statistics as text (default)")
    parser.add_argument("--json", dest="format", action="store_const", const="json",
                        help="Print the summary as JSON")
    args = parser.parse_args()

    try:
        raster = load_subsidence_raster(args.input)
    except rasterio.errors.RasterioIOError as exc:
        parser.error(str(exc))

    summary = raster.summary
    if args.format == "json":
        print(json.dumps({
            "bounds": raster.bounds._asdict(),
            "extent": raster.extent,
            "crs": raster.crs.to_string() if raster.crs else None,
            "shape": raster.shape,
            **summary,
        }, indent=2, allow_nan=False))
        return

    left, right, bottom, top = raster.extent
    rows, columns = raster.shape
    print(f"CRS: {raster.crs} | Shape: {rows} rows x {columns} columns")
    print(f"Bounds: x [{left:.6f}, {right:.6f}], y [{bottom:.6f}, {top:.6f}]")
    print(f"Valid pixels: {summary['valid_pixels']:,} / {summary['total_pixels']:,}")
    print(f"Period: {PERIOD_YEARS} years (negative values indicate subsidence)")
    for label, key in (
        ("Cumulative displacement (ft)", "feet"),
        ("Cumulative displacement (m)", "metres"),
        ("Mean annual rate (mm/yr)", "mm_per_year"),
    ):
        stats = summary[key]
        formatted = ", ".join(
            f"{name}={value:.4f}" if value is not None else f"{name}=n/a"
            for name, value in stats.items()
        )
        print(f"{label}: {formatted}")


if __name__ == "__main__":
    main()
