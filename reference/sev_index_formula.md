# Spectral Index Formula

This function retrieves the formula of a spectral index based on its
acronym and satellite code.

## Usage

``` r
sev_index_formula(spiAcronym, satCode, config = sev_config_get())
```

## Arguments

- spiAcronym:

  The acronym of the spectral index.

- satCode:

  The satellite code.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md),
  with your own indices.

## Value

Character. The formula of the spectral index corresponding to the given
acronym and satellite code.

## Examples

``` r
formula <- sev_index_formula("TCTB", "MOD")
```
