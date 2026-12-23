# Check that this computer is ready

Checks what the package needs to work with Google Earth Engine and says
how to fix what is missing. It does not connect to Google or change
anything.

## Usage

``` r
sev_setup(config = sev_config_get(), quiet = FALSE)
```

## Arguments

- config:

  Settings created with [`sev_config()`](sev_config.md).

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
