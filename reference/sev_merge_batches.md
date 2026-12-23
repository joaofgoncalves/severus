# Join batches into products

Joins the files of all batches and saves each layer in its own file.
Where fires of two batches overlap, the most recent one is kept, as
inside each batch.

## Usage

``` r
sev_merge_batches(files, outPaths, COG = FALSE)
```

## Arguments

- files:

  Paths of the files exported for the batches.

- outPaths:

  Paths of the new files, named with the layers to save: severity
  indicators, `DATE`, `NPRE` or `NPOST`.

- COG:

  Add tiles and overviews for faster display? (default: FALSE)

## Value

`outPaths`, invisibly.

## Examples

``` r
# Two small batches side by side: ignition date and RBR
files <- c(tempfile(fileext = ".tif"), tempfile(fileext = ".tif"))
for(i in 1:2){
  r <- terra::rast(xmin = 300 * i, xmax = 300 * i + 300, ymin = 0, ymax = 300,
                   resolution = 30, nlyrs = 2, crs = "EPSG:32755",
                   vals = rep(c(18000 + i, 1000 * i), each = 100))
  names(r) <- c("DATE", "RBR")
  terra::writeRaster(r, files[i], datatype = "INT4S")
}
out <- c(RBR = tempfile(fileext = ".tif"))
sev_merge_batches(files, out)
terra::rast(out)
#> class       : SpatRaster
#> size        : 10, 20, 1  (nrow, ncol, nlyr)
#> resolution  : 30, 30  (x, y)
#> extent      : 300, 900, 0, 300  (xmin, xmax, ymin, ymax)
#> coord. ref. : WGS 84 / UTM zone 55S (EPSG:32755)
#> source      : file1cd22dbf36f5.tif
#> name        :  RBR
#> min value   : 1000
#> max value   : 2000
```
