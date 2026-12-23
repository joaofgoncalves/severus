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

  Settings created with [`sev_config()`](sev_config.md).

- ...:

  Other arguments of [`sev_job_add()`](sev_job_add.md).

## Value

`sev_job_export()` returns the path and `sev_job_import()` the new job
numbers, invisibly.
