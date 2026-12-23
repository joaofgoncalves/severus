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

  Settings to start with. By default, `severus.yml` in the working
  folder if it exists, or the settings of the session.

- ...:

  Arguments of
  [`shiny::runApp()`](https://rdrr.io/pkg/shiny/man/runApp.html), such
  as `port` or `launch.browser`.

## Value

Nothing. The app runs until it is closed.

## Details

Jobs run in another R process: closing the browser or the app does not
stop them.

The app never asks for passwords. Use [`sev_connect()`](sev_connect.md)
in R once before, to save the login.

The app is meant for your own computer. Anyone who can open it can use
your account.

## Examples

``` r
if (FALSE) { # \dontrun{
sev_app()
} # }
```
