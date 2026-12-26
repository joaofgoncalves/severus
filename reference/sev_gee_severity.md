# Severity image of a set of fires

Describes the severity calculation in Google Earth Engine, without
running it. The result can be exported with
[`sev_gee_export()`](https://joaogoncalves.cc/severus/reference/sev_gee_export.md).

## Usage

``` r
sev_gee_severity(
  task,
  fires,
  config = sev_config_get(),
  indicators = sev_severity_indicator(task),
  extra = NULL
)
```

## Arguments

- task:

  An object of class `task`, from
  [`sev_task_get()`](https://joaogoncalves.cc/severus/reference/sev_task_get.md).

- fires:

  An `ee.FeatureCollection` with the ignition date of each fire in the
  field `fire_date` (year-month-day), for example from
  [`sev_fires_filter()`](https://joaogoncalves.cc/severus/reference/sev_fires_filter.md).

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

- indicators:

  Severity indicators to calculate from the same images. By default, the
  ones of the task.

- extra:

  Also return the spectral index before (`"PRE"`) and after (`"POST"`)
  the fire?

## Value

An `ee.Image` with one band per indicator and three more: `DATE`, the
ignition date of the fire in each pixel (days since 1970-01-01), and
`NPRE` and `NPOST`, the number of clear observations before and after
the fire.

## Details

Every fire is calculated on its own: images are searched around **its
own ignition date**, so all fires get the same post-fire period, counted
from the day each one started. The pre-fire period is the same period of
the year, one or more years before (homologous year).

Indicators are multiplied by 10000 and stored as whole numbers. Pixels
without clear observations before or after the fire have no data. Where
fires of the same year overlap, the most recent one is kept.

`DELTA` is the index before the fire minus the index after it, `RBR` is
`DELTA / (before + 1.001)` and `RDT` is
`DELTA / sqrt(max(abs(before), floor))`. The floor keeps `RDT` finite
where the index before the fire is zero: 0.07 for NBR, 0.05 for NBRP,
0.03 for NBR2 and 0.02 for NBRSWIR. Pixels with negative reflectance in
a band of the index are left out of every image.

## Examples

``` r
if (FALSE) { # \dontrun{
# Image of one task, to use in your own Earth Engine code
fires <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2020)
image <- sev_gee_severity(task, fires)
image$bandNames()$getInfo()
} # }
```
