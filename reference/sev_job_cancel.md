# Cancel jobs

Stops the exports of a job in Google Earth Engine and marks it as
cancelled. What was already processed is kept:
[`sev_job_retry()`](https://joaofgoncalves.github.io/severus/reference/sev_job_retry.md)
continues from there.

## Usage

``` r
sev_job_cancel(jobID, config = sev_config_get())
```

## Arguments

- jobID:

  Job numbers.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The job numbers, invisibly.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_job_cancel(3)
} # }
```
