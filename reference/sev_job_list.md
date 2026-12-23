# List jobs, batches, fires, products and messages

Reads the project database. Nothing is changed and no connection is
needed, so these functions can be used while another session runs the
jobs.

## Usage

``` r
sev_job_list(status = NULL, config = sev_config_get())

sev_job_batches(jobID = NULL, config = sev_config_get())

sev_job_fires(jobID = NULL, config = sev_config_get())

sev_job_products(jobID = NULL, config = sev_config_get())

sev_job_log(jobID = NULL, n = 50, config = sev_config_get())
```

## Arguments

- status:

  Show only jobs with these states: `"waiting"`, `"ready"`, `"running"`,
  `"done"`, `"failed"` or `"cancelled"`.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

- jobID:

  Job numbers. If `NULL`, all jobs.

- n:

  Number of messages, the most recent ones.

## Value

A data frame. In `sev_job_list()`, `progress` is the share of batches
that were downloaded and costs are in EECU-hours. In `sev_job_fires()`,
`fireID` is the identifier in the dataset, and `id` the one that Earth
Engine uses. Times are in UTC.

## Examples

``` r
config <- sev_config(projectDir = tempdir())
sev_job_list(config = config)
#>  [1] jobID            status           stage            progress        
#>  [5] satCode          modisProduct     baseIndex        indicators      
#>  [9] burntAreaDataset referenceYear    preFireType      preFireRef      
#> [13] postFireRef      minFireSize      procLevel        crsCode         
#> [17] nFires           areaHa           nBatches         eecuEstimate    
#> [21] eecuUsed         completeOn       provisional      error           
#> [25] note             created          updated          finished        
#> <0 rows> (or 0-length row.names)
```
