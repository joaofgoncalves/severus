# Plot severity after a fire

Shows the median of each period, with the range between the 25th and
75th percentiles, for the burned area and the control.

## Usage

``` r
sev_plot_monitor(x, layer = NULL, fire = NULL, ...)
```

## Arguments

- x:

  Result of
  [`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md)
  with `stats = TRUE`.

- layer:

  Indicator to show, or `"POST"` for the spectral index after the fire.
  By default, the first indicator.

- fire:

  Fire to show, if there are several. By default, the first.

- ...:

  Other arguments of
  [`plot()`](https://rdrr.io/r/graphics/plot.default.html).

## Value

The values in the plot, invisibly.

## Examples

``` r
if (FALSE) { # \dontrun{
m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 24, stats = TRUE,
                      control = sev_control_ring())
sev_plot_monitor(m)
} # }
```
