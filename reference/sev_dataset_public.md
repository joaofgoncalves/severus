# Describe a public burned area dataset

Gives the description of some well-known datasets, ready for
[`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
They have no special treatment: any other dataset can be described with
[`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md).

## Usage

``` r
sev_dataset_public(
  name = c("GlobFire", "MTBS", "EFFIS"),
  file = NULL,
  code = NULL
)
```

## Arguments

- name:

  `"GlobFire"` (all the world, 2001 to 2020), `"MTBS"` (United States,
  large fires since 1984) or `"EFFIS"` (Europe, Middle East and North
  Africa).

- file:

  For EFFIS, path of the file with burned areas from the EFFIS web page.
  The other two are read from Google Earth Engine.

- code:

  Short code for file names, if you want another one.

## Value

A list of class `sev_dataset`.

## Details

GlobFire groups MODIS burned area pixels, so its dates and limits are
less precise. It is useful where there is no better dataset. In EFFIS, 1
January is used for unknown dates and these fires are left out.

Check the licence and the citation of each dataset on its web page.

## Examples

``` r
sev_dataset_public("GlobFire")
#> $name
#> [1] "GlobFire"
#> 
#> $code
#> [1] "GF"
#> 
#> $asset
#> [1] "JRC/GWIS/GlobFire/v2/FinalPerimeters"
#> 
#> $dateField
#> [1] "IDate"
#> 
#> $yearField
#> NULL
#> 
#> $areaField
#> NULL
#> 
#> $idField
#> [1] "Id"
#> 
#> $dateFormat
#> [1] "time"
#> 
#> $excludeDates
#> NULL
#> 
#> $url
#> [1] "https://doi.org/10.1038/s41597-019-0312-2"
#> 
#> $file
#> NULL
#> 
#> $layer
#> NULL
#> 
#> $dateQuality
#> NULL
#> 
#> attr(,"class")
#> [1] "sev_dataset"
```
