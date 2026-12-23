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
  [`sev_fire_year()`](sev_fire_year.md).

- areaField:

  Field with the burned area in hectares, if there is one. Otherwise the
  area is calculated from the polygons.

- idField:

  Field that identifies each fire, if there is one.

- dateFormat:

  How dates are written. `NULL`: text that starts with `YYYY-MM-DD`.
  `"time"`: Earth Engine time numbers. Otherwise a pattern, for example
  `"dd/MM/yyyy"`.

- excludeDates:

  Dates to leave out because the dataset uses them as placeholders for
  unknown dates. Must match the field text exactly; `{year}` is replaced
  by the reference year. For example `"{year}-01-01 00:00:00"`.

- url:

  Web page of the dataset, written to the product metadata.

- file:

  File with the polygons, instead of an asset: any format that GDAL
  reads. The path can be relative to the project folder.

- layer:

  Layer of the file, if it has several.

- dateQuality:

  For files, field with the quality of the dates, or one value for all
  fires, such as `"approximate"`.

## Value

A list of class `sev_dataset`.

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
