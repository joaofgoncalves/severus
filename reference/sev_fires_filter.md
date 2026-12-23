# Select the fires to process

Gets burned area polygons from a Google Earth Engine asset and keeps
those of one year, above a minimum size and with an ignition date. Works
with any dataset: the field names come from
[`sev_dataset()`](sev_dataset.md).

## Usage

``` r
sev_fires_filter(
  baGEEasset,
  referenceYear,
  minFireSizeHa = 5,
  dateField,
  yearField,
  areaField,
  excludeDates = NULL
)
```

## Arguments

- baGEEasset:

  The GEE asset with the burned area polygons.

- referenceYear:

  The year (or fire year) to select.

- minFireSizeHa:

  The minimum fire size in hectares.

- dateField:

  Name of the field with the ignition date.

- yearField:

  Name of the field with the year.

- areaField:

  Name of the field with the burned area in hectares.

- excludeDates:

  Placeholder dates to leave out. `{year}` is replaced by the reference
  year.

## Value

The selected fires as an `ee.FeatureCollection`.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_fires_filter("projects/my-project/assets/fires", 2025, 10,
                 "fire_date", "fire_year", "area_ha")
} # }
```
