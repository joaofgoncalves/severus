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
  [`sev_fires_filter()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_filter.md).

- crs:

  Coordinate system of the limits: EPSG code or WKT.

## Value

A data frame with one row per fire: `id` (the number that Earth Engine
uses), `fireDate`, `areaHa`, `xmin`, `ymin`, `xmax`, `ymax`, and
`fireID`, the identifier in the dataset.

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs a connection: sev_connect()
fires <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2023)
table <- sev_fires_table(fires, crs = 32755)
table$batch <- sev_fires_batch(table)
} # }
```
