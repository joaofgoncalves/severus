# Get or set the active settings

Functions use the active settings unless you pass others through their
`config` argument. The active settings last for the R session.

## Usage

``` r
sev_config_get()

sev_config_set(config)
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

`sev_config_get()` returns the active settings, or the default ones if
none were set. `sev_config_set()` returns the previous settings,
invisibly.

## Examples

``` r
old <- sev_config_set(sev_config(projectCode = "ABC"))
sev_config_get()$projectCode
#> [1] "ABC"
sev_config_set(old)
```
