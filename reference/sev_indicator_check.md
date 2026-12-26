# Can a severity indicator be used with a spectral index?

`DELTA` is calculated with every index. `RBR` and `RDT` were designed
for NBR: they divide by the index before the fire, which only makes
sense for an index from -1 to 1 that falls with fire. They are accepted
with the burn ratios, `NBR`, `NBR2`, `NBRSWIR` and `NBRP`. With other
indices they change sign, become unstable or only repeat `DELTA`.

## Usage

``` r
sev_indicator_check(baseIndex, severityIndicator, config = sev_config_get())
```

## Arguments

- baseIndex:

  Spectral indices.

- severityIndicator:

  Severity indicators.

- config:

  Settings created with
  [`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md).
  With `anyIndicator = TRUE` every pair is accepted.

## Value

Text with one sentence for each pair that is not accepted, or
`character(0)`.

## Examples

``` r
sev_indicator_check("NBR", c("DELTA", "RBR", "RDT"))
#> character(0)
sev_indicator_check("NDVI", c("DELTA", "RBR"))
#> [1] "RBR was designed for NBR and is not calculated with NDVI: use DELTA (or anyIndicator = TRUE in sev_config())."
```
