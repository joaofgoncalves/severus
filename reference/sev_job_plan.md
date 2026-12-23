# Preview jobs

Shows the jobs that a set of tasks would create, with problems, the date
when they can be complete and the expected cost. Nothing is saved and no
quota is used.

## Usage

``` r
sev_job_plan(tasks, count = FALSE, config = sev_config_get())
```

## Arguments

- tasks:

  Tasks from
  [`sev_task_generate()`](https://joaofgoncalves.github.io/severus/reference/sev_task_generate.md).

- count:

  Count the fires in Google Earth Engine? This is needed for the
  expected cost. Needs a connection: see
  [`sev_connect()`](https://joaofgoncalves.github.io/severus/reference/sev_connect.md).

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

A data frame with one row per job: main parameters, `indicators`, `ok`,
`message`, `completeOn`, and with `count = TRUE` also `nFires`, `areaHa`
and `eecuEstimate` (EECU-hours).

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RBR"),
                           burntAreaDataset = "MyFires", referenceYear = 2021:2022,
                           postFireRef = 3, config = config)
sev_job_plan(tasks, config = config)
#>   satCode procLevel modisProduct baseIndex burntAreaDataset referenceYear
#> 1   S2MSI       L2A           NA       NBR          MyFires          2021
#> 2   S2MSI       L2A           NA       NBR          MyFires          2022
#>   preFireRef preFireType postFireRef minFireSize crsCode
#> 1          3      moving           3          10   32755
#> 2          3      moving           3          10   32755
#>                              crsName indicators   ok message completeOn
#> 1 WGS 84 / UTM zone 55S (EPSG:32755)  DELTA,RBR TRUE         2022-04-05
#> 2 WGS 84 / UTM zone 55S (EPSG:32755)  DELTA,RBR TRUE         2023-04-05
```
