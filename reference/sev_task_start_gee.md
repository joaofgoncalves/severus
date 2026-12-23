# Start GEE Task status

This function updates the status of a task in the task table to indicate
that the associated Google Earth Engine (GEE) task has started.

## Usage

``` r
sev_task_start_gee(task, taskTable = NULL, taskTablePath)
```

## Arguments

- task:

  The task object containing information about the task.

- taskTable:

  The task table to update (optional). If not provided, it will be read
  from the specified `taskTablePath`.

- taskTablePath:

  The file path to the task table.

## Value

`TRUE` if the update is successful, `FALSE` otherwise.

## Examples

``` r
if (FALSE) { # \dontrun{
task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
sev_task_start_gee(task, taskTablePath = "tasks.csv")
} # }
```
