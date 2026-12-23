# Connect to Google Earth Engine

Starts an Earth Engine session, with access to Google Drive, using the
project in the settings.

## Usage

``` r
sev_connect(config = sev_config_get(), drive = TRUE, ...)
```

## Arguments

- config:

  Settings created with [`sev_config()`](sev_config.md).

- drive:

  Also connect to Google Drive, where products are exported?

- ...:

  Other arguments for
  [`rgee::ee_Initialize()`](https://r-spatial.github.io/rgee/reference/ee_Initialize.html),
  such as `credentials` for a service account.

## Value

`TRUE`, invisibly.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_connect(sev_config(geeProject = "my-project"))
} # }
```
