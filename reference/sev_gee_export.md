# Export a severity image

Starts the export of an image to Google Drive or Google Cloud Storage.
This uses processing quota (EECU) of the connected account.

## Usage

``` r
sev_gee_export(
  image,
  name,
  region,
  crs,
  resolution,
  config = sev_config_get(),
  cog = FALSE,
  requestID = NULL
)
```

## Arguments

- image:

  An `ee.Image`, from
  [`sev_gee_severity()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_severity.md).

- name:

  Name of the file and of the Earth Engine task.

- region:

  Area to export: `c(xmin, ymin, xmax, ymax)` in the units of `crs`.

- crs:

  Coordinate system: EPSG code or full definition (WKT).

- resolution:

  Pixel size, in the units of `crs`.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

- cog:

  Make Cloud optimized GeoTIFF? (default: FALSE)

- requestID:

  Number that Google uses to refuse the same request twice.

## Value

The Google Earth Engine export task.

## Details

All exports with the same coordinate system and pixel size share one
pixel grid, so they can be joined without changing any value.

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs a connection, and uses quota. `task` is from sev_task_get()
fires  <- sev_fires_filter("projects/my-project/assets/fires", referenceYear = 2023)
image  <- sev_gee_severity(task, fires)
export <- sev_gee_export(image, name = "my_severity", crs = 32755, resolution = 20,
                         region = c(600000, 6000000, 620000, 6020000))
sev_gee_task_wait(export)
sev_gee_download(export, outFolder = "products")
} # }
```
