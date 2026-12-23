# Add jobs

Saves jobs in the project database, ready for
[`sev_job_run()`](sev_job_run.md). Tasks that differ only in the
severity indicator become one job, because the indicators are calculated
from the same images.

## Usage

``` r
sev_job_add(tasks, provisional = FALSE, note = NA, config = sev_config_get())
```

## Arguments

- tasks:

  Tasks from [`sev_task_generate()`](sev_task_generate.md).

- provisional:

  Run even if the time windows of the last fires have not ended? If
  `FALSE`, the job waits until they have. Provisional products say so in
  the metadata.

- note:

  Free text.

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

The numbers of the new jobs, invisibly. Jobs that already exist are not
added again.

## Details

A job keeps a copy of the settings that change its results, such as
masks, dataset and projection. Later changes in the settings only affect
new jobs.
