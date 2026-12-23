# Change or remove jobs

`sev_job_edit()` changes the parameters of a job that has not started.
`sev_job_remove()` deletes jobs from the database. Product files are
kept.

## Usage

``` r
sev_job_edit(jobID, ..., config = sev_config_get())

sev_job_remove(jobID, config = sev_config_get())
```

## Arguments

- jobID:

  Job number, from [`sev_job_list()`](sev_job_list.md).
  `sev_job_remove()` accepts several.

- ...:

  New values, for example `postFireRef = 6`. Any parameter of
  [`sev_task_generate()`](sev_task_generate.md) can be changed, and also
  `provisional` and `note`.

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

The job numbers, invisibly.
