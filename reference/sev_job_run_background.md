# Run jobs in the background

Same as
[`sev_job_run()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run.md),
but in another R process, so this session stays free. It goes on after
this session is closed. Follow it with
[`sev_job_list()`](https://joaofgoncalves.github.io/severus/reference/sev_job_list.md)
and
[`sev_job_log()`](https://joaofgoncalves.github.io/severus/reference/sev_job_list.md).

## Usage

``` r
sev_job_run_background(..., config = sev_config_get())

sev_job_running(config = sev_config_get())

sev_job_stop(config = sev_config_get())
```

## Arguments

- ...:

  Arguments of
  [`sev_job_run()`](https://joaofgoncalves.github.io/severus/reference/sev_job_run.md),
  such as `maxShare`.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

`sev_job_run_background()` returns the process, invisibly.
`sev_job_running()` returns `TRUE` if the jobs of the project folder are
running, in any session. `sev_job_stop()` asks them to stop at the next
step; exports that were sent continue in Earth Engine, and are found
when jobs run again.

## Details

You need a saved login: use
[`sev_connect()`](https://joaofgoncalves.github.io/severus/reference/sev_connect.md)
once before. What the process writes is in `work/background.log` in the
project folder.

R can be closed, but the computer must stay on, awake and connected to
the internet. If it stops, exports that were already sent continue in
Google, and nothing is lost or paid twice: run it again.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_job_run_background(maxShare = 0.5)
sev_job_running()
sev_job_stop()
} # }
```
