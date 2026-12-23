# Read burned area polygons

Reads polygons from a file or an `sf` object and gives them the standard
fields of the package, whatever their names and date format are. Every
fire needs an ignition date, at least an approximate one.

## Usage

``` r
sev_fires_read(
  x,
  dateField = "fire_date",
  idField = NULL,
  areaField = NULL,
  dateFormat = NULL,
  dateQuality = NULL,
  layer = NULL,
  keep = NULL,
  fireYearStart = sev_config_get()$fireYearStart
)
```

## Arguments

- x:

  Path of a file that GDAL can read (GeoPackage, shapefile, GeoJSON,
  ...), or an `sf` object.

- dateField:

  Field with the ignition date.

- idField:

  Field that identifies each fire. If `NULL`, fires are numbered.

- areaField:

  Field with the burned area in hectares. If `NULL`, it is calculated on
  the ellipsoid, which is valid anywhere.

- dateFormat:

  How dates are written. `NULL`: dates, or text that starts with
  `YYYY-MM-DD`. Otherwise a pattern such as `"dd/MM/yyyy"`. All the
  formats are in
  [`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md).

- dateQuality:

  Field with the quality of each date, or one value for all fires, for
  example `"approximate"`. If `NULL`, `"exact"`.

- layer:

  Layer to read, in files with several.

- keep:

  Names of other fields to keep.

- fireYearStart:

  First month of the fire year. See
  [`sev_fire_year()`](https://joaofgoncalves.github.io/severus/reference/sev_fire_year.md).

## Value

An `sf` object in WGS 84 with the fields `fire_id`, `fire_date`,
`fire_year`, `area_ha`, `date_quality` and `shape_quality` (`"valid"`,
or what was changed).

## Details

To use a file in jobs there is no need to call this function: give the
path to
[`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md).
It is useful to look at the fires first, with
[`sev_fires_check()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_check.md).

Shapes that are not valid are repaired. Lines and points are removed.
Shapes that cross the 180 degree meridian are split there.
[`sev_fires_check()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_check.md)
says which ones. Fires without date are kept with an empty date, so
[`sev_fires_check()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_check.md)
can report them, but they are never processed.

## Examples

``` r
box <- function(x, y) sf::st_polygon(list(cbind(x + c(0, .1, .1, 0, 0), y + c(0, 0, .1, .1, 0))))
shapes <- sf::st_sf(day = c("15/01/2020", "03/11/2020"),
                    geometry = sf::st_sfc(box(148, -36), box(149, -36), crs = 4326))
sev_fires_read(shapes, dateField = "day", dateFormat = "dd/MM/yyyy", fireYearStart = 7)
#> Simple feature collection with 2 features and 6 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 148 ymin: -36 xmax: 149.1 ymax: -35.9
#> Geodetic CRS:  WGS 84
#>   fire_id  fire_date fire_year area_ha date_quality shape_quality
#> 1       1 2020-01-15      2019 10010.7        exact         valid
#> 2       2 2020-11-03      2020 10010.7        exact         valid
#>                         geometry
#> 1 MULTIPOLYGON (((148 -36, 14...
#> 2 MULTIPOLYGON (((149 -36, 14...
```
