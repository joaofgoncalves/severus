# Choose a coordinate system for a region

Picks a projection in metres that suits the location and width of a
region, anywhere in the world. Compact regions get their UTM zone.
Regions that are too wide for one zone, or near the poles, get an
equal-area projection centred on them.

## Usage

``` r
sev_crs_choose(x)
```

## Arguments

- x:

  An `sf` object, or a box as `c(xmin, ymin, xmax, ymax)` in degrees.
  Use `xmin > xmax` for a box that crosses the 180 degree meridian.

## Value

A list with `code` (EPSG code, or `NA` for an equal-area projection),
`label` (short name) and `wkt` (full definition).

## Details

UTM is used when the region is at most 6 degrees wide, lies within 4.5
degrees of the centre of its zone, and is between 80 degrees south and
84 degrees north. The special zones of Norway and Svalbard are not used.

## Examples

``` r
sev_crs_choose(c(147, -38, 150, -35))$label
#> [1] "32755"
sev_crs_choose(c(-125, 32, -102, 49))$label
#> [1] "LAEA"
```
