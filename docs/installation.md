---
orphan: true
---

# Alternative installation

The simple `pip install isobands` shown on the [home page](index.md) needs a
matching [`osgeo.gdal`](https://www.osgeo.org/projects/gdal/) Python binding
already in your environment. If you don't have one, or the install fails with
GDAL errors, try one of the options below.

## Let pip build the binding

You can let pip build the binding for you with the `gdal` extra. The PyPI GDAL
package is source-only: it compiles against the native GDAL library, which
must already be installed with its development headers at the matching version.

```console
pip install "isobands[gdal]"
```

The extra accepts GDAL 3.10 up to, but not including, 3.14. If pip picks a
release that does not match your native library, pin the binding to it
yourself:

```console
pip install isobands "GDAL==$(gdal-config --version)"
```

GDAL support policy: the four newest GDAL feature releases (3.10 to 3.13 today)
plus any version pinned by a downstream project. When a new feature release
ships, it is added to the test matrix and the oldest is dropped.

## Install the native library first

If the install fails with `gdal-config: No such file or directory`, the native
library is missing. Install it first, then install the `gdal` extra, or pin the
binding to the output of `gdal-config --version` as shown above.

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
