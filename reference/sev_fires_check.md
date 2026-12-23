# Check burned area polygons

Looks for fires that cannot be processed and for signs of wrong dates,
before any quota is used.

## Usage

``` r
sev_fires_check(fires, minArea = 0.5, today = Sys.Date())
```

## Arguments

- fires:

  Fires from
  [`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md).

- minArea:

  Fires smaller than this (hectares) are reported. The default is about
  5 pixels of Landsat.

- today:

  Date used to find dates in the future.

## Value

A data frame with one row per problem: `check`, `type` (`"error"`: these
fires are not processed; `"warning"`: look at them), `n`, `share` of all
fires and `fires` (a few identifiers). Without problems it has no rows.

## Details

Dates matter most, because the time windows are counted from the
ignition date of each fire. Many fires on the first day of a year or
month often mean that the real date was not known.

## Examples

``` r
square <- sf::st_buffer(sf::st_sfc(sf::st_point(c(148.5, -36.5)), crs = 4326), 1000)
fires  <- sf::st_sf(day = c("2019-12-26", NA), geometry = c(square, square))
fires  <- sev_fires_read(fires, dateField = "day")
sev_fires_check(fires)
#>              check  type n share fires
#> 1 No ignition date error 1   0.5     2
```
