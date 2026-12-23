# Generate Task Filename

This function generates a filename for a given task based on its
properties and the project settings.

## Usage

``` r
sev_task_filename(task, config = sev_config_get())
```

## Arguments

- task:

  A task object containing information about the task.

- config:

  Settings created with [`sev_config()`](sev_config.md).

## Value

A character string representing the generated filename for the task.

## Examples

``` r
if (FALSE) { # \dontrun{
task <- sev_task_get(taskID = 1, taskTablePath = "tasks.csv")
sev_task_filename(task)
} # }
```
