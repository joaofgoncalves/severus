# Check that this computer is ready

Checks what the package needs to work with Google Earth Engine and says
how to fix what is missing. It does not connect to Google or change
anything. All the steps are in the guide [Set up Earth Engine, rgee and
Google Drive](https://joaogoncalves.cc/severus/articles/setup.html).

## Usage

``` r
sev_setup(config = sev_config_get(), quiet = FALSE)
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

- quiet:

  Return the results without printing them?

## Value

A data frame with one row per check: `check`, `ok` and `detail`,
invisibly.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_setup()
} # }
```
