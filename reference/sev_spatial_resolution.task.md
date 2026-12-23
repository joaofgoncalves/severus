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
if (FALSE) { # \dontrun{
task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
sev_spatial_resolution(task)
} # }
```
