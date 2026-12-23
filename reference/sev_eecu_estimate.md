# Expected Earth Engine cost

Estimates the processing needed for a job, from the number of fires and
the burned area. The finished jobs of the project with the same
satellite are used to correct the estimate. Before there are any,
general values are used, which can be wrong by several times, because
cost depends on the number of images and on the distance between fires.

## Usage

``` r
sev_eecu_estimate(satCode, nFires, areaHa, config = sev_config_get())
```

## Arguments

- satCode:

  Satellite code. See
  [`sev_sensors()`](https://joaofgoncalves.github.io/severus/reference/sev_sensors.md).

- nFires:

  Number of fires.

- areaHa:

  Burned area, in hectares.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A list with `eecu` (EECU-hours) and `basis`: the number of past jobs, or
"general value".

## Examples

``` r
sev_eecu_estimate("S2MSI", nFires = 40, areaHa = 5000,
                  config = sev_config(projectDir = tempdir()))
#> $eecu
#> [1] 0.495
#> 
#> $basis
#> [1] "general value"
#> 
```
