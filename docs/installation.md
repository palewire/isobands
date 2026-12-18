---
orphan: true
---

# Alternative installation

The simple `pip install isobands` shown on the [home page](index.md) needs a
matching [`osgeo.gdal`](https://www.osgeo.org/projects/gdal/) Python binding
already in your environment. If you don't have one, or the install fails with
GDAL errors, try one of the options below.

## Let pip build the binding

You can let pip build the binding for you by choosing a GDAL version. The PyPI
GDAL package is source-only: it compiles against the native GDAL library, which
must already be installed with its development headers at the matching version.
The latest tested version is GDAL 3.13.2.

```console
pip install "isobands[gdal313]"
```

Installers for `gdal310`, `gdal311` and `gdal312` are also available.

## Install the native library first

If the install fails with `gdal-config: No such file or directory`, the native
library is missing. Install it first, then choose the extra matching the output
of `gdal-config --version`.

On macOS:

```console
brew install gdal
```

On Debian and Ubuntu:

```console
apt install libgdal-dev
```

## Use conda-forge

Alternatively, get the GDAL bindings from conda-forge, then install
`isobands` with pip as usual:

```console
conda install -c conda-forge gdal
pip install isobands
```

Once installed, run `python -m isobands check` to confirm everything works.
