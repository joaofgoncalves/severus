# Convert Task to Data Frame

This function converts a task object into a data frame, where each
column represents a task parameter and the corresponding value.

## Usage

``` r
sev_task_to_df(task)
```

## Arguments

- task:

  A task object containing information about the task.

## Value

A data frame with two columns: "taskParam" representing the task
parameter names, and "taskValue" representing the corresponding task
values.

## Examples

``` r
if (FALSE) { # \dontrun{
task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
sev_task_to_df(task)
} # }
```
