# Follow burn severity after a fire

Makes severity rasters for one or more fires at regular intervals after
the ignition date, for as long as there are images. **This uses
processing quota** of the connected account.

## Usage

``` r
sev_monitor_fire(
  fires,
  satCode,
  baseIndex = "NBR",
  indicators = "RBR",
  months = 24,
  step = 3,
  stats = FALSE,
  classes = NULL,
  control = NULL,
  adjust = FALSE,
  provisional = FALSE,
  modisProduct = NA,
  procLevel = "L2A",
  folder = file.path(config$projectDir, "monitor"),
  verbose = TRUE,
  config = sev_config_get()
)
```

## Arguments

- fires:

  Fires from
  [`sev_fires_read()`](https://joaogoncalves.cc/severus/reference/sev_fires_read.md).

- satCode, modisProduct, procLevel:

  Satellite. See
  [`sev_sensors()`](https://joaogoncalves.cc/severus/reference/sev_sensors.md).

- baseIndex:

  Spectral index.

- indicators:

  Severity indicators. `RBR` and `RDT` only with the burn ratios: see
  [`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md).

- months:

  Months after the fire to follow.

- step:

  Length of each period, in months.

- stats:

  Also calculate a table of metrics from the rasters? The rasters of the
  index before and after the fire are then saved too.

- classes:

  Limits of severity classes, in the units of the indicator (not
  multiplied by 10000), for example `c(0.1, 0.27, 0.44, 0.66)`. The
  table then has the area of each class. If there are several
  indicators, a list named with the indicators.

- control:

  Unburned area for comparison:
  [`sev_control_ring()`](https://joaogoncalves.cc/severus/reference/sev_control_ring.md),
  or an `sf` object with your own polygon. If `NULL`, there is none.

- adjust:

  Also save rasters with the median of the control subtracted? Needs
  `control`.

- provisional:

  Include the periods that have not ended?

- folder:

  Folder for the results. Each fire has its own folder inside.

- verbose:

  Show messages?

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).
  If `crs` is `"auto"`, each fire gets the best projection for its
  location.

## Value

A list of class `sev_monitor`:

- `rasters`: one row per file, with `fire_id`, `month` (end of the
  period), `start`, `end`, `area` (`"burned"`, `"control"` or
  `"adjusted"`), `layer` and `path`.

- `stats`: the metrics (`NULL` without `stats = TRUE`), also saved as
  `metrics.csv`.

- `fires` and `controls`: the polygons.

## Details

The rasters are the main result, and are calculated as in the annual
catalogues, on the same pixel grid. The pre-fire period is always in the
last year before the fire, at the same time of the year as each
post-fire period.

Running it again adds only the new periods. Files that exist are not
calculated again, except those of periods that had not ended. If the
date, the shape, the control or the settings have changed, it stops, so
different results are not mixed in the same folder.

**Metrics.** One row per fire, period, area and layer: `mean`, `median`,
`sd`, percentiles (`p10`, `p25`, `p75`, `p90`), number of pixels with
data (`n`) and their share of the area (`valid`, from 0 to 1). Layers
`PRE` and `POST` have the spectral index. With a control,
`controlMedian`, `adjMedian` and `adjMean` (median and mean minus the
median of the control) are added. All are calculated on this computer,
at no cost.

**Cost.**
[`sev_monitor_plan()`](https://joaogoncalves.cc/severus/reference/sev_monitor_plan.md)
shows the periods and the expected processing first.

**Control.** It can show changes that are not caused by the fire, such
as a dry year. It is only as good as its similarity with the burned
area: check that vegetation and terrain are alike before using adjusted
values. There is a warning when it has fewer than 100 pixels with data.

## Examples

``` r
if (FALSE) { # \dontrun{
fires <- sev_fires_read("my_fire.gpkg", dateField = "date")
m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36)
m$rasters

# With the optional extras
m <- sev_monitor_fire(fires, satCode = "S2MSI", months = 36, stats = TRUE,
                      control = sev_control_ring(gap = 100, width = 500))
sev_plot_monitor(m)
} # }
```
