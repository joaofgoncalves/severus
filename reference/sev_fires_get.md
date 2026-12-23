# Get fires from a dataset

Brings the polygons of one fire year to R, from any dataset in the
settings: an Earth Engine asset or a file. Use it to look at the fires,
to check them or to follow some of them with
[`sev_monitor_fire()`](https://joaofgoncalves.github.io/severus/reference/sev_monitor_fire.md).

## Usage

``` r
sev_fires_get(
  dataset,
  referenceYear,
  fireID = NULL,
  minFireSize = 0,
  maxFires = 5000,
  config = sev_config_get()
)
```

## Arguments

- dataset:

  Name of the dataset.

- referenceYear:

  Fire year.

- fireID:

  Get only these fires.

- minFireSize:

  Get only fires of at least this size, in hectares.

- maxFires:

  Stop if there are more fires than this, because it can take long.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md).

## Value

Same as
[`sev_fires_read()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_read.md),
sorted by date. `region` in the settings is used. Broken polygons of an
asset, which cover the whole world, are left out with a warning.

## Examples

``` r
if (FALSE) { # \dontrun{
config <- sev_config(datasets = sev_dataset_public("MTBS"), region = c(-120, 37, -119, 38))
fires  <- sev_fires_get("MTBS", 2020, config = config)
} # }
```
