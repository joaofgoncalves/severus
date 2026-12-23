# Save and read jobs as CSV

`sev_job_export()` saves the list of jobs, to look at or edit in a
spreadsheet. `sev_job_import()` adds jobs from a CSV file with the same
column names. Only the parameters are read, with the settings of the
current session.

## Usage

``` r
sev_job_export(path, config = sev_config_get())

sev_job_import(path, ..., config = sev_config_get())
```

## Arguments

- path:

  Path of the CSV file.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

- ...:

  Other arguments of
  [`sev_job_add()`](https://joaofgoncalves.github.io/severus/reference/sev_job_add.md).

## Value

`sev_job_export()` returns the path and `sev_job_import()` the new job
numbers, invisibly.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
                     projectDir = tempfile("severus"))
tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RBR"),
                           burntAreaDataset = "MyFires", referenceYear = 2020,
                           postFireRef = c(3, 6), config = config)
sev_job_add(tasks, config = config)
path <- tempfile(fileext = ".csv")
sev_job_export(path, config = config)
read.csv(path)[c("satCode", "referenceYear", "postFireRef")]
#>   satCode referenceYear postFireRef
#> 1   L8OLI          2020           3
#> 2   L8OLI          2020           6
```
