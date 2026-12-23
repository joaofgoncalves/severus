# Earth Engine use this month

Gets the processing used by the Google Cloud project in the current
month, from all tools and users, and compares it with the quota in the
settings. Earth Engine measures processing in EECU-hours. Quotas start
again on the first day of the month, Pacific Time.

## Usage

``` r
sev_eecu_usage(config = sev_config_get(), now = Sys.time())
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md):
  `geeProject` and `eecuQuota`.

- now:

  Date and time. The month that contains it is used.

## Value

A list with `month`, `used`, `quota` and `left` (EECU-hours), and
`share` (0 to 1). Values that are not known are `NA`.

## Details

The value comes from Google Cloud Monitoring and can be some minutes
late.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_eecu_usage(sev_config(geeProject = "my-project", eecuQuota = 1000))
} # }
```
