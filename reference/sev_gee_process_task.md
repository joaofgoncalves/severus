# Process GEE Task

Calculates one task in Google Earth Engine and starts its export to
Google Drive, in a single file. This uses processing quota (EECU) of the
connected account.

## Usage

``` r
sev_gee_process_task(task, config = sev_config_get(), cog = FALSE)
```

## Arguments

- task:

  An object of class `task`, from [`sev_task_get()`](sev_task_get.md).

- config:

  Settings created with [`sev_config()`](sev_config.md). They provide
  the burned area dataset, region, product name and Google Drive folder.

- cog:

  Make Cloud optimized GeoTIFF? (default: FALSE)

## Value

The Google Earth Engine export task.

## Details

It is meant for one fire or a few fires close together. Larger sets need
to be processed in batches.

## Examples

``` r
if (FALSE) { # \dontrun{
geeTask <- sev_gee_process_task(task)
sev_gee_task_wait(geeTask, verbose = TRUE)
} # }
```
