# Satellites available

Lists the satellites and products that can be used, their pixel size and
the period with data in Google Earth Engine.

## Usage

``` r
sev_sensors()
```

## Value

A data frame with one row per satellite code and MODIS product:
`satCode`, `modisProduct`, `name`, `resolution` (metres), `start` and
`end` (`NA` while the satellite is active), and `lagDays`, the usual
wait until images are available.

## Details

`lagDays` is an approximate value, used to decide when a time window is
complete. Landsat images take longest because the final version (Tier 1)
is published some weeks after the image is taken.

`LTH` joins all Landsat satellites.

## Examples

``` r
sev_sensors()
#>    satCode modisProduct                            name resolution      start
#> 1    S2MSI         <NA>             Sentinel-2a/b/c/MSI         20 2017-03-28
#> 2     L5TM         <NA>                    Landsat-5/TM         30 1984-03-16
#> 3    L7ETM         <NA>                  Landsat-7/ETM+         30 1999-05-28
#> 4    L8OLI         <NA>                   Landsat-8/OLI         30 2013-03-18
#> 5    L9OLI         <NA>                   Landsat-9/OLI         30 2021-10-31
#> 6      LTH         <NA> Landsat Harmonized (LT-5,7,8,9)         30 1984-03-16
#> 7      MOD      MOD09A1                     Terra/MODIS        500 2000-02-18
#> 8      MOD      MOD13Q1                     Terra/MODIS        250 2000-02-18
#> 9      MYD      MYD09A1                      Aqua/MODIS        500 2002-07-04
#> 10     MYD      MYD13Q1                      Aqua/MODIS        250 2002-07-04
#>           end lagDays
#> 1        <NA>       5
#> 2  2012-05-05      30
#> 3  2024-01-19      30
#> 4        <NA>      30
#> 5        <NA>      30
#> 6        <NA>      30
#> 7  2026-12-01      20
#> 8  2026-12-01      30
#> 9        <NA>      20
#> 10       <NA>      30
```
