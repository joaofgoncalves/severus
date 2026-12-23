# Describe a burned area dataset

Tells the package where a burned area dataset is and what its fields are
called, so any set of dated polygons can be used.

## Usage

``` r
sev_dataset(
  name,
  code,
  asset = NULL,
  dateField = "fire_date",
  yearField = NULL,
  areaField = NULL,
  idField = NULL,
  dateFormat = NULL,
  excludeDates = NULL,
  url = NULL,
  file = NULL,
  layer = NULL,
  dateQuality = NULL
)
```

## Arguments

- name:

  Name used to refer to the dataset, for example in a task table.

- code:

  Short code (letters only) used in product file names.

- asset:

  Google Earth Engine asset with the polygons.

- dateField:

  Field with the ignition date.

- yearField:

  Field with the year of each fire, if there is one. Otherwise the year
  is taken from the ignition date. If your fire year does not start in
  January, this field must hold the fire year: see
  [`sev_fire_year()`](https://joaofgoncalves.github.io/severus/reference/sev_fire_year.md).
  Only for assets: with a file, the year always comes from the ignition
  date.

- areaField:

  Field with the burned area in hectares, if there is one. Otherwise the
  area is calculated from the polygons.

- idField:

  Field that identifies each fire, if there is one.

- dateFormat:

  How dates are written. `NULL`: text that starts with `YYYY-MM-DD`.
  `"time"`: Earth Engine time numbers. Otherwise a pattern, for example
  `"dd/MM/yyyy"`. See *Ignition dates* below.

- excludeDates:

  Dates to leave out, because the dataset uses them when the day is not
  known. Write them as year-month-day, whatever the format of the
  dataset is, or as they are in the field. `{year}` is replaced by the
  reference year. For example `"{year}-01-01"`. In an asset, a date with
  a time, such as `"{year}-01-01 00:00:00"`, only leaves out the fires
  with exactly that text, so fires with a real time on that day are
  kept.

- url:

  Web page of the dataset, written to the product metadata.

- file:

  File with the polygons, instead of an asset: any format that GDAL
  reads. The path can be relative to the project folder.

- layer:

  Layer of the file, if it has several.

- dateQuality:

  Field with the quality of the dates, or one value for all fires, such
  as `"approximate"`.
  [`sev_fires_check()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_check.md)
  reports the dates that are not `"exact"`.

## Value

A list of class `sev_dataset`.

## Ignition dates

|  |  |  |
|----|----|----|
| Accepted | Example | `dateFormat` |
| Field of type date, or date and time (files) |  | `NULL` |
| Text, year first | `2024-08-31`, `2024-08-31 14:30` | `NULL` |
| Text, year first, with slashes | `2024/08/31` | `"yyyy/MM/dd"` |
| Text, day first | `31/08/2024`, `31-08-2024`, `31.08.2024` | `"dd/MM/yyyy"`, `"dd-MM-yyyy"`, `"dd.MM.yyyy"` |
| Text, month first | `08/31/2024` | `"MM/dd/yyyy"` |
| Text or number, without separators | `20240831` | `"yyyyMMdd"` |
| Earth Engine time, in milliseconds (assets) | `1725062400000` | `"time"` |

A time after the date is ignored. Years with two digits, names of
months, and a year or a month alone are not accepted.

## Examples

``` r
sev_dataset("MyFires", code = "MF", asset = "projects/my-project/assets/fires",
            dateField = "ignition")
#> $name
#> [1] "MyFires"
#> 
#> $code
#> [1] "MF"
#> 
#> $asset
#> [1] "projects/my-project/assets/fires"
#> 
#> $dateField
#> [1] "ignition"
#> 
#> $yearField
#> NULL
#> 
#> $areaField
#> NULL
#> 
#> $idField
#> NULL
#> 
#> $dateFormat
#> NULL
#> 
#> $excludeDates
#> NULL
#> 
#> $url
#> NULL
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

# Polygons in a file
sev_dataset("Survey", code = "SV", file = "survey.gpkg", dateField = "day",
            dateFormat = "dd/MM/yyyy")
#> $name
#> [1] "Survey"
#> 
#> $code
#> [1] "SV"
#> 
#> $asset
#> NULL
#> 
#> $dateField
#> [1] "day"
#> 
#> $yearField
#> NULL
#> 
#> $areaField
#> NULL
#> 
#> $idField
#> NULL
#> 
#> $dateFormat
#> [1] "dd/MM/yyyy"
#> 
#> $excludeDates
#> NULL
#> 
#> $url
#> NULL
#> 
#> $file
#> [1] "survey.gpkg"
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
