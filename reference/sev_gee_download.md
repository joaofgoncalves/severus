# Download an export

Downloads the files of one export that has ended, from Google Drive or
Google Cloud Storage. Large images have several files.

## Usage

``` r
sev_gee_download(geeTask, outFolder, config = sev_config_get())
```

## Arguments

- geeTask:

  The export task, or its name.

- outFolder:

  Folder for the files.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The paths of the files.

## Examples

``` r
if (FALSE) { # \dontrun{
# Needs a connection: sev_connect()
sev_gee_download("my_severity", outFolder = "products")
} # }
```
