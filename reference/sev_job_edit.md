# Change or remove jobs

`sev_job_edit()` changes the parameters of a job that has not started.
`sev_job_remove()` deletes jobs from the database, with their messages,
list of fires and cost. Product files are kept.

## Usage

``` r
sev_job_edit(jobID, ..., config = sev_config_get())

sev_job_remove(jobID, config = sev_config_get())
```

## Arguments

- jobID:

  Job number, from
  [`sev_job_list()`](https://joaofgoncalves.github.io/severus/reference/sev_job_list.md).
  `sev_job_remove()` accepts several, for example
  `sev_job_list("done")$jobID` for all finished jobs.

- ...:

  New values, for example `postFireRef = 6`. Any parameter of
  [`sev_task_generate()`](https://joaofgoncalves.github.io/severus/reference/sev_task_generate.md)
  can be changed, and also `provisional` and `note`.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The job numbers, invisibly.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755,
                     projectDir = tempfile("severus"))
tasks <- sev_task_generate(satCode = "L8OLI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RBR"),
                           burntAreaDataset = "MyFires", referenceYear = 2020,
                           postFireRef = c(3, 6), config = config)
sev_job_add(tasks, config = config)
sev_job_edit(1, minFireSize = 50, note = "Only large fires", config = config)
sev_job_remove(2, config = config)
```
