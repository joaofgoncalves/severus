# severus: Burn Severity Mapping with Google Earth Engine

Calculates burn severity rasters from satellite time series in Google
Earth Engine, for any set of dated burned area polygons. Each fire is
compared with the same period one or more years before it (the
homologous year), using multi-temporal median composites.

## Details

Start with
[`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md)
to describe your project and
[`sev_setup()`](https://joaogoncalves.cc/severus/reference/sev_setup.md)
to check your computer and Google Earth Engine login. Or open the app,
with
[`sev_app()`](https://joaogoncalves.cc/severus/reference/sev_app.md).

## Guides

Start:

- [Set up Earth Engine, rgee and Google
  Drive](https://joaogoncalves.cc/severus/articles/setup.html)

- [Get started](https://joaogoncalves.cc/severus/articles/severus.html):
  from a file with fires to a raster

- [Use the app](https://joaogoncalves.cc/severus/articles/app.html)

Understand the results:

- [How severity is
  calculated](https://joaogoncalves.cc/severus/articles/methods.html),
  and its limits

- [Choose the satellite and the
  index](https://joaogoncalves.cc/severus/articles/satellites.html)

- [Files, names and
  metadata](https://joaogoncalves.cc/severus/articles/products.html)

Go further:

- [Large catalogues and the
  quota](https://joaogoncalves.cc/severus/articles/catalogues.html)

- [Follow a fire over
  time](https://joaogoncalves.cc/severus/articles/follow.html)

- [Servers, scripts and other ways to log
  in](https://joaogoncalves.cc/severus/articles/servers.html)

They are also in R, without internet, if you installed a released
version of the package: `browseVignettes("severus")` opens the list.

## See also

Useful links:

- <https://github.com/joaofgoncalves/severus>

- <https://joaogoncalves.cc/severus/>

- Report bugs at <https://github.com/joaofgoncalves/severus/issues>

## Author

**Maintainer**: Joao Goncalves <joao.goncalves@cibio.up.pt> (Also wrote
all the code of SeverusPT, the earlier version)
