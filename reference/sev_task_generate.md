# Generate Tasks

Creates one task for each combination of the parameters.

## Usage

``` r
sev_task_generate(
  taskTable = NULL,
  satCode,
  procLevel = "L2A",
  modisProduct = NA,
  baseIndex,
  severityIndicator,
  burntAreaDataset,
  referenceYear,
  preFireRef = 3,
  preFireType = "moving",
  postFireRef,
  minFireSize = 10,
  config = sev_config_get()
)
```

## Arguments

- taskTable:

  An optional existing tasks table to append the generated tasks to.

- satCode:

  The satellite code.

- procLevel:

  The processing level.

- modisProduct:

  The MODIS product. Only used for MODIS.

- baseIndex:

  The base index.

- severityIndicator:

  The severity indicator: `"DELTA"`, `"RBR"` or `"RDT"`. `RBR` and `RDT`
  are only accepted with the burn ratios (`NBR`, `NBR2`, `NBRSWIR` and
  `NBRP`): see
  [`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md).

- burntAreaDataset:

  Name of a burned area dataset in the settings.

- referenceYear:

  The year of the fires, or the fire year.

- preFireRef:

  The size of the time windows, in months.

- preFireType:

  `"moving"` for the same period in a year before the fire (homologous
  year), or `"fixed"` for a window that ends at the fire.

- postFireRef:

  The end of the post-fire window, in months after the fire. It cannot
  be smaller than `preFireRef`, or the window would start before the
  fire.

- minFireSize:

  The minimum fire size, in hectares.

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).

## Value

A data frame with one row per task, after the rows of `taskTable`.

## See also

[`sev_task_values()`](https://joaogoncalves.cc/severus/reference/sev_task_values.md)
for the values accepted.

## Examples

``` r
config <- sev_config(
  datasets = sev_dataset("MyFires", code = "MF",
                         asset = "projects/my-project/assets/fires"),
  crs = 32755
)
tasks <- sev_task_generate(satCode = "S2MSI", baseIndex = "NBR",
                           severityIndicator = c("DELTA", "RBR"),
                           burntAreaDataset = "MyFires", referenceYear = 2024,
                           postFireRef = c(3, 6), config = config)
tasks[, c("severityIndicator", "referenceYear", "postFireRef", "crsCode")]
#>   severityIndicator referenceYear postFireRef crsCode
#> 1             DELTA          2024           3   32755
#> 2               RBR          2024           3   32755
#> 3             DELTA          2024           6   32755
#> 4               RBR          2024           6   32755
```
