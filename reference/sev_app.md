# Open the severus app

An app in the browser to choose the settings, read and check fires, plan
and run jobs, follow the quota, and see the products. It uses the same
functions and the same project folder as R code, so both can be used
together.

## Usage

``` r
sev_app(config = NULL, ...)
```

## Arguments

- config:

  The folder of a project, or settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
  By default, `severus.yml` in the working folder if it exists, or the
  settings of the session.

- ...:

  Arguments of
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html), such
  as `port` or `launch.browser`.

## Value

Nothing. The app runs until it is closed.

## Details

A line at the top says what the next step is, and the "?" next to each
field explains it. See
[`vignette("severus")`](https://joaofgoncalves.github.io/severus/articles/severus.md)
for the five steps.

Jobs run in another R process: closing the browser, the app or R does
not stop them. The computer must stay on, awake and connected. While
they run, a bar at the top of every page shows the step and how much is
ready, and a window says when they finished.

To see the jobs again after closing the app, open it with the project
folder, as in `sev_app("my-folder")`, or choose the folder with
**Browse** in the Setup page. If the computer was turned off, use
**Run** again: work that was sent to Earth Engine is found there, and is
not paid twice.

The app never asks for passwords. Use
[`sev_connect()`](https://joaofgoncalves.github.io/severus/reference/sev_connect.md)
in R once before, to save the login.

The app is meant for your own computer. Anyone who can open it can use
your account.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_app()

# A project that exists
sev_app("my-folder")
} # }
```
