# Expected Earth Engine cost

Estimates the processing needed for a job, from the burned area. The
cost per hectare comes from the finished jobs of the project with the
same satellite. Before there are any, a general value is used, which can
be wrong by several times.

## Usage

``` r
sev_eecu_estimate(satCode, areaHa, config = sev_config_get())
```

## Arguments

- satCode:

  Satellite code. See [`sev_sensors()`](sev_sensors.md).

- areaHa:

  Burned area, in hectares.

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

A list with `eecu` (EECU-hours) and `basis`: the number of past jobs, or
"general value".

## Examples

``` r
sev_eecu_estimate("S2MSI", areaHa = 5000, config = sev_config(projectDir = tempdir()))
#> $eecu
#> [1] 2.5
#> 
#> $basis
#> [1] "general value"
#> 
```
