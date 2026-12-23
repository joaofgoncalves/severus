# Convert Zeros to NA in Raster

This function reads a raster file, converts all zero values to NA
(missing values), and optionally writes the modified raster to the same
file.

## Usage

``` r
sev_raster_zeros_to_na(rstPath, writeRast = TRUE, COG = FALSE, ...)
```

## Arguments

- rstPath:

  A character string representing the path to the raster file.

- writeRast:

  A logical value indicating whether to write the modified raster to the
  same file. Default is TRUE.

- COG:

  Make Cloud optimized GeoTIFF? (default: FALSE)

- ...:

  Additional arguments to be passed to the writeRaster function if
  writeRast is TRUE.

## Value

The modified raster.
