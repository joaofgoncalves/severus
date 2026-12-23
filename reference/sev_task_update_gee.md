# Update GEE Task

This function updates the status and information of a Google Earth
Engine (GEE) task in the task table.

## Usage

``` r
sev_task_update_gee(geeTask, task, taskTable = NULL, taskTablePath)
```

## Arguments

- geeTask:

  The GEE task object to update.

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
geeTask <- sev_gee_process_task(task)
sev_task_update_gee(geeTask, task, taskTablePath = "tasks.csv")
} # }
```
