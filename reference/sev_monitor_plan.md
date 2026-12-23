# Periods and cost of following a fire

Shows what
[`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md)
would calculate, before any quota is used. It does not connect to
Google.

## Usage

``` r
sev_monitor_plan(
  fires,
  satCode,
  baseIndex = "NBR",
  months = 24,
  step = 3,
  control = NULL,
  provisional = FALSE,
  modisProduct = NA,
  procLevel = "L2A",
  config = sev_config_get()
)
```

## Arguments

- fires:

  Fires from
  [`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md).

- satCode, modisProduct, procLevel:

  Satellite. See
  [`sev_sensors()`](https://joaofgoncalves.github.io/severus/reference/sev_sensors.md).

- baseIndex:

  Spectral index.

- months:

  Months after the fire to follow.

- step:

  Length of each period, in months.

- control:

  Unburned area for comparison:
  [`sev_control_ring()`](https://joaofgoncalves.github.io/severus/reference/sev_control_ring.md),
  or an `sf` object with your own polygon. If `NULL`, there is none.

- provisional:

  Include the periods that have not ended?

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).
  If `crs` is `"auto"`, each fire gets the best projection for its
  location.

## Value

A data frame with one row per fire: `fire_id`, `periods` that can be
calculated now, periods that are still `open`, `area_ha`, `control_ha`
(`NA` without a control) and `eecu`, the expected processing in
EECU-hours. Periods that you already have are not calculated again, so
the real cost can be lower. It is a general value, which can be wrong by
several times.

## Examples

``` r
square <- sf::st_buffer(sf::st_sfc(sf::st_point(c(148.5, -36.5)), crs = 4326), 1000)
fire   <- sev_fires_read(sf::st_sf(day = "2019-12-26", geometry = square), dateField = "day")
config <- sev_config(projectDir = tempdir())

# An unburned area for comparison costs more, because it is also calculated
sev_monitor_plan(fire, "HLS", months = 24, config = config)
#>   fire_id periods open  area_ha control_ha      eecu
#> 1       1       8    0 319.2638         NA 0.1036623
sev_monitor_plan(fire, "HLS", months = 24, control = sev_control_ring(), config = config)
#>   fire_id periods open  area_ha control_ha      eecu
#> 1       1       8    0 319.2638   429.9094 0.2099802
```
