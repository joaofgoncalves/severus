# Try a job again

Continues a failed or cancelled job, or repeats part of a finished one.
By default, only the batches that failed are repeated.

## Usage

``` r
sev_job_retry(
  jobID,
  from = c("failed", "download", "prepare"),
  config = sev_config_get()
)
```

## Arguments

- jobID:

  Job numbers.

- from:

  Where to start again: `"failed"` (only what failed), `"download"` (get
  all files again, no new processing), or `"prepare"` (everything,
  including the list of fires: **uses quota again**).

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

The job numbers, invisibly. Use [`sev_job_run()`](sev_job_run.md) to run
them.
