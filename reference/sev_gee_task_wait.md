# Wait for an export

Waits until one export ends, showing its state.

## Usage

``` r
sev_gee_task_wait(geeTask, sleep = 60, verbose = FALSE)
```

## Arguments

- geeTask:

  The export task.

- sleep:

  Seconds between two checks.

- verbose:

  Show messages?

## Value

The last state, as in
[`sev_gee_task_status()`](https://joaofgoncalves.github.io/severus/reference/sev_gee_task_status.md).
