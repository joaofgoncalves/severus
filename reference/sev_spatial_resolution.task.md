# Spatial Resolution for Task

This function determines the spatial resolution for a given task based
on the satellite code and MODIS product (if applicable).

## Usage

``` r
sev_spatial_resolution(x)

# S3 method for class 'task'
sev_spatial_resolution(x)
```

## Arguments

- x:

  A task object containing information about the satellite code and the
  MODIS product (if applicable).

## Value

The spatial resolution in meters.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
                            burntAreaDataset = "MyFires", referenceYear = 2023,
                            postFireRef = 6, config = config)
task   <- sev_task_get(tasks, taskID = 1)
sev_spatial_resolution(task)
#> [1] 20
```
