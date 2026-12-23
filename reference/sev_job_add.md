# Add jobs

Saves jobs in the project database, ready for
[`sev_job_run()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run.md).
Tasks that differ only in the severity indicator become one job, because
the indicators are calculated from the same images.

## Usage

``` r
sev_job_add(tasks, provisional = FALSE, note = NA, config = sev_config_get())
```

## Arguments

- tasks:

  Tasks from
  [`sev_task_generate()`](https://joaofgoncalves.github.io/severus/reference/sev_task_generate.md).

- provisional:

  Run even if the time windows of the last fires have not ended? If
  `FALSE`, the job waits until they have. Provisional products say so in
  the metadata.

- note:

  Free text.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The numbers of the new jobs, invisibly. Jobs that already exist are not
added again.

## Details

A job keeps a copy of the settings that change its results, such as
masks, dataset and projection. Later changes in the settings only affect
new jobs.

## Examples

``` r
# Planning needs no connection to Google
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
                     projectDir = tempfile("severus"))
tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RBR"),
                           burntAreaDataset = "MyFires", referenceYear = 2020,
                           postFireRef = c(3, 6), config = config)
sev_job_add(tasks, config = config)
sev_job_list(config = config)
#>   jobID status   stage progress satCode modisProduct baseIndex indicators
#> 1     1  ready prepare        0   L8OLI         <NA>       NBR  DELTA,RBR
#> 2     2  ready prepare        0   L8OLI         <NA>       NBR  DELTA,RBR
#>   burntAreaDataset referenceYear preFireType preFireRef postFireRef minFireSize
#> 1          MyFires          2020      moving          3           3          10
#> 2          MyFires          2020      moving          3           6          10
#>   procLevel crsCode nFires areaHa nBatches eecuEstimate eecuUsed completeOn
#> 1       L2A   32755     NA     NA       NA           NA       NA 2021-04-30
#> 2       L2A   32755     NA     NA       NA           NA       NA 2021-07-29
#>   provisional error note             created             updated finished
#> 1       FALSE  <NA> <NA> 2026-12-23 22:07:42 2026-12-23 22:07:42     <NA>
#> 2       FALSE  <NA> <NA> 2026-12-23 22:07:42 2026-12-23 22:07:42     <NA>
```
