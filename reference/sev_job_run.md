# Run jobs

`sev_job_run()` runs the jobs of the project until they end: it lists
the fires, exports them in batches from Google Earth Engine, downloads
the files, joins them into products and writes the metadata. **This uses
processing quota.**

## Usage

``` r
sev_job_run(
  jobID = NULL,
  maxActive = 5,
  maxShare = 1,
  removeRemote = FALSE,
  wait = 60,
  verbose = TRUE,
  config = sev_config_get()
)

sev_job_sync(
  jobID = NULL,
  maxActive = 5,
  maxShare = 1,
  removeRemote = FALSE,
  verbose = TRUE,
  config = sev_config_get()
)
```

## Arguments

- jobID:

  Job numbers. If `NULL`, all jobs that have not ended.

- maxActive:

  Most exports at the same time in Google Earth Engine.

- maxShare:

  Stop sending exports when this share of the monthly quota (`eecuQuota`
  in the settings) would be passed. `1` is the whole quota.

- removeRemote:

  Remove the files from Google Drive (to the bin) or from the bucket
  when a job is done?

- wait:

  Seconds between two checks.

- verbose:

  Show messages?

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

The list of jobs, invisibly. See
[`sev_job_list()`](https://joaofgoncalves.github.io/severus/reference/sev_job_list.md).

## Details

It can be stopped at any time. Running it again, also after a crash or
on another day, continues from where it was. Exports go on at Google in
the meantime, and are not sent twice.

`sev_job_sync()` does the same in one pass and returns, without waiting
for exports. It is useful in scheduled scripts.

One problem does not stop the other jobs. Downloads are tried again up
to three times. A batch that is too large for Google Earth Engine is
split in two. A job that cannot continue is marked as failed: see
[`sev_job_log()`](https://joaofgoncalves.github.io/severus/reference/sev_job_list.md)
and
[`sev_job_retry()`](https://joaofgoncalves.github.io/severus/reference/sev_job_retry.md).

Only one session at a time can run the jobs of a project folder.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_job_add(tasks)
sev_job_run()
sev_job_list()
} # }
```
