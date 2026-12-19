# Ground Subsidence in the Tulare Basin

A reproducible Python project for mapping Sentinel-1A InSAR land subsidence
in the Tulare Basin of California's Central Valley. It reads a vertical
displacement GeoTIFF and produces an annualized velocity map and a JSON summary.

![Ground Subsidence in the Tulare Basin](output/subsidence_map.png)

## Key Findings

The sample spans **June 2015 to April 2026** (10.80 years).
Negative values indicate downward motion.

| Metric | Result |
| --- | ---: |
| Maximum cumulative subsidence | **−2.41 m** (−7.92 ft) |
| Peak annualized subsidence rate | **−224 mm/yr** |
| Mean vertical velocity | **−28 mm/yr** |
| Valid pixels at approximately 100 m resolution | **894,239** |

The peak rate is the largest downward rate averaged over the full study period
at a single pixel. The mean is calculated across all valid pixels in the sample.

## Quick Start

Use Python 3 and run the following commands from a terminal.

```bash
git clone https://github.com/DAIYiran/insar-subsidence.git
cd insar-subsidence
pip install -r requirements.txt
python3 run.py
```

The default run reads the bundled GeoTIFF and writes two files.

| Output | Contents |
| --- | --- |
| `output/subsidence_map.png` | 2400 × 1440 annualized vertical velocity map |
| `output/summary.json` | Raster metadata, valid-pixel count, and displacement and velocity statistics |

Use `--input` for a compatible displacement GeoTIFF and `--output-dir` to
write both outputs to a different directory.

```bash
python3 run.py --input data/central_valley_tulare_2015_2026.tif --output-dir output/custom
```

Run the test suite with the standard library's `unittest` runner.

```bash
python3 -m unittest discover -s tests -v
```

## Data Source

The public **Sentinel-1A InSAR Vertical Displacement** dataset comes from
the California Department of Water Resources (DWR) and TRE ALTAMIRA.
[California Natural Resources Agency Open Data Portal](https://data.cnra.ca.gov/dataset/tre-altamira-insar-subsidence)

The bundled `data/central_valley_tulare_2015_2026.tif` is a **6.6 MB**
sample cropped to the Tulare Basin subsidence area around Corcoran.
It contains 1,330 rows × 1,320 columns in **EPSG:4326**.

## Method

1. Read cumulative vertical displacement from the GeoTIFF and mask nodata
   pixels before computing statistics.
2. Convert displacement from feet to metres using 0.3048 m per foot.
   Convert metres to millimetres and divide by the elapsed years to compute
   the average vertical velocity in mm/yr.
3. Map velocity with a diverging `RdBu` palette centered on zero (red for
   subsidence and blue for uplift). The color scale uses linear spacing, so
   each interval takes up space in proportion to its numeric width.

## Project Structure

```text
.
├── README.md
├── requirements.txt
├── run.py                                  # Command-line entry point
├── data/
│   └── central_valley_tulare_2015_2026.tif  # Sample displacement raster
├── output/
│   ├── subsidence_map.png                  # Map preview
│   └── summary.json                        # Generated locally and ignored by Git
├── src/
│   ├── load_data.py                        # Raster loading and statistics
│   └── plot_map.py                         # Map and color scale
└── tests/                                  # Data, plotting, CLI, and README checks
```
