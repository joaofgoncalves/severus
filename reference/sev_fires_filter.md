# Select the fires of a year

Selects burned areas in a Google Earth Engine dataset by year, size and
date, and gives them the same field names, whatever the dataset uses.

## Usage

``` r
sev_fires_filter(
  baGEEasset,
  referenceYear,
  minFireSizeHa = 5,
  dateField = "fire_date",
  yearField = NULL,
  areaField = NULL,
  idField = NULL,
  dateFormat = NULL,
  excludeDates = NULL,
  fireYearStart = 1,
  region = NULL,
  dateQuality = NULL
)
```

## Arguments

- baGEEasset:

  Asset of the dataset, or an `ee.FeatureCollection`.

- referenceYear:

  Year of the fires.

- minFireSizeHa:

  Minimum fire size, in hectares.

- dateField:

  Field with the ignition date.

- yearField:

  Field with the year of the fire. If `NULL`, the year is taken from the
  ignition date.

- areaField:

  Field with the burned area in hectares. If `NULL`, the area is
  calculated from the polygon.

- idField:

  Field that identifies the fire. If `NULL`, the Earth Engine index.

- dateFormat:

  How dates are written. `NULL`: text that starts with year, month and
  day, as in `2024-08-15`. `"time"`: Earth Engine time numbers.
  Otherwise a pattern, for example `"dd/MM/yyyy"`.

- excludeDates:

  Dates that mean "unknown" in the dataset: see
  [`sev_dataset()`](https://joaofgoncalves.github.io/severus/reference/sev_dataset.md).
  `{year}` is replaced by the year, for example `"{year}-01-01"`.

- fireYearStart:

  First month of the fire year, when `yearField` is `NULL`.

- region:

  Keep only fires that touch this area: `c(xmin, ymin, xmax, ymax)` in
  degrees. If `NULL`, all fires are used.

- dateQuality:

  Field with the quality of the dates, or one value for all fires. If
  `NULL`, it is not in the result.

## Value

An `ee.FeatureCollection` with the fields `fire_id`, `fire_date`
(year-month-day, as text) and `area_ha`, and `date_quality` when
`dateQuality` is given.

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs a connection: sev_connect()
fires <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2023,
                          minFireSizeHa = 10, dateField = "ignition",
                          dateFormat = "dd/MM/yyyy", excludeDates = "{year}-01-01")
fires$size()$getInfo()
} # }
```
