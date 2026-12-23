# List the fires of a collection

Gets the identifier, ignition date, area and limits of each fire from
Google Earth Engine. The limits are in the coordinate system of the
product.

## Usage

``` r
sev_fires_table(fires, crs)
```

## Arguments

- fires:

  An `ee.FeatureCollection`, from
  [`sev_fires_filter()`](sev_fires_filter.md).

- crs:

  Coordinate system of the limits: EPSG code or WKT.

## Value

A data frame with one row per fire: `id`, `fireDate`, `areaHa`, `xmin`,
`ymin`, `xmax` and `ymax`.
