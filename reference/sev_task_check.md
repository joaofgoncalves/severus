# Check a task before running it

Looks for problems that would waste processing quota: no satellite
images for the time windows, an index that the satellite cannot provide,
an indicator that is not calculated with the index
([`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md)),
or a post-fire window that is not complete yet. Nothing is sent to
Google.

## Usage

``` r
sev_task_check(
  task,
  config = sev_config_get(),
  fireDates = NULL,
  today = sev_today()
)
```

## Arguments

- task:

  An object of class `task`, from
  [`sev_task_get()`](https://joaogoncalves.cc/severus/reference/sev_task_get.md).

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

- fireDates:

  First and last ignition dates, if known. Otherwise the limits of the
  reference year are used.

- today:

  Date used to decide if the windows have ended.

## Value

A list with `ok` (can it run?), `problems` and `warnings` (text), and
`completeOn`, the date from which the product is complete.

## Details

Each fire has its own time window, counted from its ignition date. The
product is complete when the window of the last fire has ended and its
images are available.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = "RBR", burntAreaDataset = "MyFires",
                           referenceYear = 2017, postFireRef = 3, config = config)
sev_task_check(sev_task_get(tasks, taskID = 1), config)
#> $ok
#> [1] TRUE
#> 
#> $problems
#> character(0)
#> 
#> $warnings
#> [1] "Some fires will have no data: S2MSI has images from 2017-03-28 to now."                                                  
#> [2] "Some regions have no level 2 Sentinel-2 images before December 2018. Level 1 images (procLevel = \"L1C\") start in 2015."
#> 
#> $completeOn
#> [1] "2018-04-05"
#> 
```
