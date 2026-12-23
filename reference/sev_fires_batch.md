# Split fires into batches

Groups fires that are close together, so each group can be calculated
and exported on its own. Only the location is used: the ignition date of
each fire is kept and fires of any date can be in the same batch.

## Usage

``` r
sev_fires_batch(fireTable, maxFires = 50, maxWidth = 150000, n = NULL)
```

## Arguments

- fireTable:

  A data frame from
  [`sev_fires_table()`](https://joaofgoncalves.github.io/severus/reference/sev_fires_table.md).

- maxFires:

  Most fires in a batch.

- maxWidth:

  Largest width and height of a batch, in the units of the coordinate
  system (metres). A fire that is larger gets its own batch.

- n:

  Number of batches, instead of the two limits: `1` puts all fires
  together. There is at least one fire in each batch.

## Value

Whole numbers: the batch of each fire.

## Details

The area is split in two at the middle of its longest side, as many
times as needed. Fires that are close together stay in the same batch.

## Examples

``` r
fires <- data.frame(xmin = c(0, 100, 90000), ymin = 0, xmax = c(50, 150, 90050), ymax = 50)
sev_fires_batch(fires, maxFires = 2)
#> [1] 1 1 2
sev_fires_batch(fires, n = 1)
#> [1] 1 1 1
```
