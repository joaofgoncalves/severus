# Check the status of a Google Earth Engine (GEE) task and wait until completion

This function checks the status of a GEE task at regular intervals and
waits until the task is completed, failed, or cancelled.

## Usage

``` r
sev_gee_task_wait(geeTask, sleep = 60, verbose = FALSE)
```

## Arguments

- geeTask:

  The GEE task object.

- sleep:

  The number of seconds to sleep between status checks (default is 60
  seconds).

- verbose:

  If TRUE, verbose output will be printed during the status check
  (default is FALSE).

## Value

The final status of the GEE task as a list.

## Details

The function initializes the `status` variable as "RUNNING" and starts a
timer. It then enters a `repeat` loop where it calls the
`sev_gee_task_status` function to retrieve the current status of the GEE
task. The loop continues until the task status is one of "COMPLETED",
"FAILED", "CANCELLED", or "CANCEL_REQUESTED". During each iteration, the
function calculates the time difference and prints the GEE process ID,
task status, and approximate run time if `verbose` is set to TRUE.

Once the loop is exited, the function checks the final status and prints
appropriate messages if `verbose` is TRUE. It then returns the final
status of the GEE task as a list.

## See also

[`sev_gee_task_status`](sev_gee_task_status.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'geeTask' is a valid GEE task object
sev_gee_task_wait(geeTask)
} # }
```
