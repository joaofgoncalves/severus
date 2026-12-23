# Process GEE Task

Calculates one severity product in Google Earth Engine and starts its
export to Google Drive. This uses processing quota (EECU) of the
connected account.

## Usage

``` r
sev_gee_process_task(
  task,
  config = sev_config_get(),
  boundBox = NULL,
  cog = FALSE
)
```

## Arguments

- task:

  An object of class `task`, from [`sev_task_get()`](sev_task_get.md).

- config:

  Settings created with [`sev_config()`](sev_config.md). They provide
  the burned area dataset, region, product name and Google Drive folder.

- boundBox:

  Area to export, as an `ee.Geometry`. By default, the region in the
  settings.

- cog:

  Make Cloud optimized GeoTIFF? (default: FALSE)

## Value

The Google Earth Engine export task.

## Details

For each fire, median composites of the post-fire window and of the same
period before the fire are compared, using the ignition date of that
fire.

## Examples

``` r
if (FALSE) { # \dontrun{
geeTask <- sev_gee_process_task(task)
sev_gee_task_wait(geeTask, verbose = TRUE)
} # }
```
