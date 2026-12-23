# Post-Fire Window Days for Task

This function calculates the number of days in the post-fire window for
a given task, based on the pre-fire and post-fire references.

## Usage

``` r
sev_post_window_days(x, ...)

# S3 method for class 'task'
sev_post_window_days(x, ...)
```

## Arguments

- x:

  A task object containing information about the pre-fire and post-fire
  references.

- ...:

  Not used.

## Value

A numeric vector with two elements: the number of days in the post-fire
window from pre-fire reference to post-fire reference, and the number of
days in the post-fire reference.

## Examples

``` r
config <- sev_config(datasets = sev_dataset("MyFires", code = "MF"), crs = 32755)
tasks  <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR", severityIndicator = "RBR",
                            burntAreaDataset = "MyFires", referenceYear = 2023,
                            postFireRef = 6, config = config)
task   <- sev_task_get(tasks, taskID = 1)
sev_post_window_days(task)
#> [1]  91 180
```
