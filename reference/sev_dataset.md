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
  yearField = "fire_year",
  areaField = "area_ha",
  excludeDates = NULL,
  url = NULL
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

  Field with the ignition date. Dates must start with `YYYY-MM-DD`.

- yearField:

  Field with the year of each fire. If your fire year does not start in
  January, this field must hold the fire year: see
  [`sev_fire_year()`](sev_fire_year.md).

- areaField:

  Field with the burned area in hectares.

- excludeDates:

  Dates to leave out because the dataset uses them as placeholders for
  unknown dates. Must match the field text exactly; `{year}` is replaced
  by the reference year. For example `"{year}-01-01 00:00:00"`.

- url:

  Web page of the dataset, written to the product metadata.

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
#> [1] "fire_year"
#> 
#> $areaField
#> [1] "area_ha"
#> 
#> $excludeDates
#> NULL
#> 
#> $url
#> NULL
#> 
#> attr(,"class")
#> [1] "sev_dataset"
```
