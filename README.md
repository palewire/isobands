# isobands

An easy way to make filled contour maps with Python.

`isobands` converts a regular two-dimensional
[xarray](https://xarray.dev/) raster into filled contour polygons backed by a
[GeoPandas](https://geopandas.org/) `GeoDataFrame`.

## Install

`isobands` needs an installed, matching `osgeo.gdal` Python binding. If your
Conda or system-managed environment already provides one of the
[tested baselines](docs/index.md), install the package directly:

```sh
pip install isobands
```

For a pip-managed binding, first install the native GDAL library with its
development files. The PyPI GDAL package is source-only, and without them the
build fails with `gdal-config: No such file or directory`. Then use the `gdal`
extra:

```sh
pip install "isobands[gdal]"
```

The extra accepts any GDAL from 3.10 up to, but not including, 3.14. The binding
must match your native library, so if pip picks the wrong release, pin it
yourself: `pip install isobands "GDAL==$(gdal-config --version)"`. See the
[installation guide](docs/installation.md) for platform instructions.

GDAL support policy: the four newest GDAL feature releases (3.10 to 3.13 today)
plus any version pinned by a downstream project. When a new feature release
ships, add it to the test matrix and drop the oldest.

After installation, verify the active GDAL bindings and run a small in-memory
contour test:

```sh
python -m isobands check
```

Python callers can inspect the same structured report with `isobands.check()`.
Use `python -m isobands check --json` for machine-readable output.

## Quick start

```python
import numpy as np
import xarray as xr

import isobands

data = xr.DataArray(
    np.array([[0.0, 1.0, 2.0], [1.0, 2.0, 3.0], [2.0, 3.0, 4.0]]),
    dims=("y", "x"),
    coords={"x": [0.0, 1.0, 2.0], "y": [2.0, 1.0, 0.0]},
)
bands = isobands.from_raster(data, levels=[1.5, 2.5], crs="EPSG:4326")
print(bands[["min_value", "max_value", "geometry"]])
```

The result always has the stable `min_value`, `max_value`, and `geometry`
columns and a GeoPandas CRS. Exactly one of `levels` or `interval` is required.
Use `levels` for strictly increasing interior thresholds, or `interval` for
integral thresholds. Values equal to a threshold belong to the upper band.

Regular one-dimensional rectilinear coordinates are required, and coordinate
names do not imply a CRS. Pass `crs=` explicitly when metadata is absent or
ambiguous. Explicit finite `nodata` takes precedence over `_FillValue` and
`missing_value`; otherwise nonfinite cells are excluded. Dask-backed arrays
are materialized eagerly for GDAL's in-memory dataset. See the
[guide](docs/index.md) for usage examples and the
[API reference](docs/api.md).

## Real-world example

The runnable [NOAA/NCEP example](examples/air_temperature.py) uses the pinned
fixture in `examples/data/`, calls `from_raster()` with Kelvin levels and
`EPSG:4326`, checks the schema, CRS, and geometry validity, and dissolves
components with GeoPandas:

```sh
python examples/air_temperature.py
```

The [ERA5 MapLibre example](examples/era5_maplibre.py) downloads the global
daily high temperature for August 16, 2020, creates five-degree Celsius
isobands, and writes GeoJSON for the accompanying
[`era5_maplibre.html`](examples/era5_maplibre.html) page. It requires a
Copernicus Climate Data Store API key and the optional `cdsapi`, `h5netcdf`,
and `h5py` packages.

## Documentation

The hosted documentation is intended for
[palewi.re/docs/isobands/](https://palewi.re/docs/isobands/). The source is in
[`docs/`](docs/), with a guide covering installation, quick start, and the MapLibre
examples, plus back pages for alternative installation and the API reference. Benchmarks and their
reference data remain in [`benchmarks/`](benchmarks/).
