# Add your own spectral index

Describes a spectral index with a formula, so it can be used like the
ones of the package. Give it to
[`sev_config()`](https://joaogoncalves.cc/severus/reference/sev_config.md)
in `indices`, and use its code as `baseIndex`.

## Usage

``` r
sev_index(code, formula, name = code)
```

## Arguments

- code:

  Short code, used in tasks and file names. Capital letters and numbers.

- formula:

  Formula with the names of the bands: `Blue`, `Green`, `Red`, `NIR`,
  `SWIR1` and `SWIR2`. Some satellites also have `Coastal`, `RE1` to
  `RE4` and `NIR2`: see
  [`sev_sensors()`](https://joaogoncalves.cc/severus/reference/sev_sensors.md).
  Use `+ - * / **`, parentheses, comparisons (1 if true, 0 if false),
  and the functions `pow`, `sqrt`, `abs`, `exp`, `log`, `log10`, `min`
  and `max`.

- name:

  Full name, for the metadata.

## Value

A list of class `sev_index`.

## Details

Bands are reflectance, from 0 to 1. Water and deep shadow can have small
negative values.

Severity is the index before the fire minus the index after it. If your
index rises after a fire, multiply it by -1, so that burned areas have
positive values.

Pixels with a negative reflectance in a band of the formula are left
out.

Your index is calculated with `DELTA`. `RBR` and `RDT` were designed for
NBR and are only accepted with the burn ratios of the package: see
[`sev_indicator_check()`](https://joaogoncalves.cc/severus/reference/sev_indicator_check.md).

## Examples

``` r
ndii <- sev_index("NDII2", "(NIR - SWIR2) / (NIR + SWIR2 + Red)", "NBR with the red band")
config <- sev_config(indices = ndii)
"NDII2" %in% sev_task_values(config)$baseIndex
#> [1] TRUE
```
