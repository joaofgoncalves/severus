# Write Tasks Table

This function writes a task table to a specified file path. Uses a file
lock over the to ensure concurrence management.

## Usage

``` r
sev_task_write_table(taskTable, taskTablePath)
```

## Arguments

- taskTable:

  The task table to be written (data frame).

- taskTablePath:

  The file path where the task table should be written.

## Value

TRUE if the writing is successful, FALSE otherwise.
