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
`end` (`NA` while the satellite is active), `lagDays`, the usual wait
until images are available, and `bands`, the bands that a spectral index
can use. All satellites have the same band names.

## Details

`lagDays` is an approximate value, used to decide when a time window is
complete. Landsat images take longest because the final version (Tier 1)
is published some weeks after the image is taken.

`LTH` joins all Landsat satellites, `HLS` the two parts of NASA's
Harmonized Landsat Sentinel-2, and `VIIRS` the satellites S-NPP and
NOAA-21.

`HLS` has an image every few days, with Sentinel-2 adjusted to Landsat
8. `VIIRS` (vegetation products of 16 days) continues the MODIS series:
Terra stopped in December 2026. Its bands are wider than those of MODIS,
so do not mix the two in one series.

## Examples

``` r
sev_sensors()
#>    satCode modisProduct                                        name resolution
#> 1    S2MSI         <NA>                         Sentinel-2a/b/c/MSI         20
#> 2     L5TM         <NA>                                Landsat-5/TM         30
#> 3    L7ETM         <NA>                              Landsat-7/ETM+         30
#> 4    L8OLI         <NA>                               Landsat-8/OLI         30
#> 5    L9OLI         <NA>                               Landsat-9/OLI         30
#> 6      LTH         <NA>             Landsat Harmonized (LT-5,7,8,9)         30
#> 7      HLS         <NA> Harmonized Landsat Sentinel-2 (L30 and S30)         30
#> 8   HLSL30         <NA>                          Landsat-8/9 of HLS         30
#> 9   HLSS30         <NA>                           Sentinel-2 of HLS         30
#> 10     MOD      MOD09A1                                 Terra/MODIS        500
#> 11     MOD      MOD13Q1                                 Terra/MODIS        250
#> 12     MYD      MYD09A1                                  Aqua/MODIS        500
#> 13     MYD      MYD13Q1                                  Aqua/MODIS        250
#> 14   VIIRS         <NA>                  VIIRS of S-NPP and NOAA-21        500
#> 15 VNP13A1         <NA>                                 S-NPP/VIIRS        500
#> 16 VJ213A1         <NA>                               NOAA-21/VIIRS        500
#>         start        end lagDays                                          bands
#> 1  2017-03-28       <NA>       5 Blue Green Red RE1 RE2 RE3 NIR RE4 SWIR1 SWIR2
#> 2  1984-03-16 2012-05-05      30                 Blue Green Red NIR SWIR1 SWIR2
#> 3  1999-05-28 2024-01-19      30                 Blue Green Red NIR SWIR1 SWIR2
#> 4  2013-03-18       <NA>      30         Coastal Blue Green Red NIR SWIR1 SWIR2
#> 5  2021-10-31       <NA>      30         Coastal Blue Green Red NIR SWIR1 SWIR2
#> 6  1984-03-16       <NA>      30                 Blue Green Red NIR SWIR1 SWIR2
#> 7  2013-04-11       <NA>       5                 Blue Green Red NIR SWIR1 SWIR2
#> 8  2013-04-11       <NA>       5                 Blue Green Red NIR SWIR1 SWIR2
#> 9  2015-11-28       <NA>       5                 Blue Green Red NIR SWIR1 SWIR2
#> 10 2000-02-18 2026-12-01      20            Blue Green Red NIR NIR2 SWIR1 SWIR2
#> 11 2000-02-18 2026-12-01      30                             Blue Red NIR SWIR2
#> 12 2002-07-04       <NA>      20            Blue Green Red NIR NIR2 SWIR1 SWIR2
#> 13 2002-07-04       <NA>      30                             Blue Red NIR SWIR2
#> 14 2012-01-17       <NA>      60            Blue Green Red NIR NIR2 SWIR1 SWIR2
#> 15 2012-01-17       <NA>      60            Blue Green Red NIR NIR2 SWIR1 SWIR2
#> 16 2023-02-10       <NA>      30            Blue Green Red NIR NIR2 SWIR1 SWIR2
```
