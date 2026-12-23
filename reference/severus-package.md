# severus: Burn Severity Mapping with Google Earth Engine

Calculates burn severity rasters from satellite time series in Google
Earth Engine, for any set of dated burned area polygons. Each fire is
compared with the same period one or more years before it (the
homologous year), using multi-temporal median composites.

## Details

Start with
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md)
to describe your project and
[`sev_setup()`](https://joaofgoncalves.github.io/severus/reference/sev_setup.md)
to check your computer and Google Earth Engine login.

## See also

Useful links:

- <https://github.com/joaofgoncalves/severus>

- Report bugs at <https://github.com/joaofgoncalves/severus/issues>

## Author

**Maintainer**: Joao Goncalves <joao.goncalves@cibio.up.pt> (Also wrote
all the code of SeverusPT, the earlier version)
