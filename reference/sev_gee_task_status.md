# State of an export

Reads the state of one export of
[`sev_gee_process_task()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_process_task.md)
or
[`sev_gee_export()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_export.md).
Jobs do this by themselves: see
[`sev_job_run()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run.md).

## Usage

``` r
sev_gee_task_status(geeTask)
```

## Arguments

- geeTask:

  The export task.

## Value

A list with `id`, `description`, `state`, `error` and `eecu`
(EECU-hours, when it has ended).
