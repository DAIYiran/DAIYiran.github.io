"""Generate a subsidence map and JSON summary from a GeoTIFF."""

import argparse
import json
from pathlib import Path

from rasterio.errors import RasterioError

from src.load_data import load_subsidence_raster
from src.plot_map import plot_subsidence_map


ROOT = Path(__file__).resolve().parent


def measurement(value, unit):
    return "n/a" if value is None else f"{value:.2f} {unit}"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--input", type=Path, default=ROOT / "data" / "central_valley_tulare_2015_2026.tif",
        help="Input GeoTIFF path",
    )
    parser.add_argument(
        "--output-dir", type=Path, default=ROOT / "output", help="Directory for the PNG and JSON",
    )
    args = parser.parse_args()
    input_path = args.input.resolve()
    output_dir = args.output_dir.resolve()

    if not input_path.exists():
        parser.error(f"Input file does not exist: {input_path}")
    try:
        raster = load_subsidence_raster(input_path)
    except (RasterioError, OSError) as exc:
        parser.error(f"Cannot read input file {input_path}: {exc}")

    summary_path = output_dir / "summary.json"
    summary = {
        "input_file": str(input_path),
        "crs": raster.crs.to_string() if raster.crs else None,
        "shape": raster.shape,
        "bounds": raster.bounds._asdict(),
        "extent": raster.extent,
        **raster.summary,
    }
    try:
        output_dir.mkdir(parents=True, exist_ok=True)
        summary_path.write_text(
            json.dumps(summary, indent=2, allow_nan=False) + "\n", encoding="utf-8",
        )
        map_path = plot_subsidence_map(input_path, output_dir / "subsidence_map.png")
    except (RasterioError, OSError, ValueError) as exc:
        parser.error(f"Cannot generate outputs for {input_path}: {exc}")

    rates = summary["mm_per_year"]
    print(f"Input file: {input_path}")
    print(f"Valid pixels: {summary['valid_pixels']:,}")
    print(f"Maximum cumulative subsidence: {measurement(summary['metres']['min'], 'm')}")
    print(f"Peak annual subsidence: {measurement(rates['min'], 'mm/yr')}")
    print(f"Mean annual vertical velocity: {measurement(rates['mean'], 'mm/yr')}")
    print(f"Map saved to: {map_path}")
    print(f"Summary saved to: {summary_path}")


if __name__ == "__main__":
    main()
