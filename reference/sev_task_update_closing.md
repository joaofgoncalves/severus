# Update Closing Task status

This function updates the status of a closing task in the task table.

## Usage

``` r
sev_task_update_closing(task, state, taskTable = NULL, taskTablePath)
```

## Arguments

- task:

  The task object containing information about the task.

- state:

  The new state of the closing task.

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
sev_task_update_closing(task, state = "COMPLETED", taskTablePath = "tasks.csv")
} # }
```
