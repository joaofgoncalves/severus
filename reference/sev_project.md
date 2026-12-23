# Project a raster to another coordinate reference system

Projects a raster, or a raster file, to any coordinate reference system.
When the input is a product file, the EPSG code in its name is replaced
by the new one.

## Usage

``` r
sev_project(x, crs, writeData = TRUE, outPath = NULL, COG = FALSE, ...)
```

## Arguments

- x:

  A raster object or the path to a raster file.

- crs:

  EPSG code of the new coordinate reference system, or any other that
  [`sf::st_crs()`](https://r-spatial.github.io/sf/reference/st_crs.html)
  reads, such as WKT or PROJ text. Without an EPSG code, `outPath` is
  needed to write a file.

- writeData:

  Write the projected raster to a new file? Default is TRUE.

- outPath:

  Path of the new file. If `NULL` and `x` is a product file, the name is
  made from it. Ignored if writeData is FALSE.

- COG:

  Make Cloud optimized GeoTIFF? (default: FALSE)

- ...:

  Additional arguments for
  [`terra::project()`](https://rspatial.github.io/terra/reference/project.html),
  such as `method`. Use `method = "near"` to keep the original pixel
  values.

## Value

The projected raster.

## Examples

``` r
r <- terra::rast(terra::ext(500000, 500300, 4000000, 4000300), resolution = 30,
                 crs = "EPSG:32755", vals = 1:100)
sev_project(r, crs = 3577, writeData = FALSE, method = "near")
#> class       : SpatRaster
#> size        : 10, 12, 1  (nrow, ncol, nlyr)
#> resolution  : 30, 30  (x, y)
#> extent      : 1125294, 1125654, -5912102, -5911802  (xmin, xmax, ymin, ymax)
#> coord. ref. : GDA94 / Australian Albers (EPSG:3577)
#> source(s)   : memory
#> name        : lyr.1
#> min value   :     1
#> max value   :   100
```
