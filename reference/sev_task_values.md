# Valid values of the task parameters

Lists the values accepted for each task parameter. Burned area datasets
are the ones in your settings.

## Usage

``` r
sev_task_values(config = sev_config_get())
```

## Arguments

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A named list.

## Examples

``` r
sev_task_values()$severityIndicator
#> [1] "DELTA"  "DLT"    "RDELTA" "RDT"    "RBR"   
```
