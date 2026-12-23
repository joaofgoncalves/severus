# Spectral Index Formula

This function retrieves the formula of a spectral index based on its
acronym and satellite code.

## Usage

``` r
sev_index_formula(spiAcronym, satCode)
```

## Arguments

- spiAcronym:

  The acronym of the spectral index.

- satCode:

  The satellite code.

## Value

Character. The formula of the spectral index corresponding to the given
acronym and satellite code.

## Examples

``` r
formula <- sev_index_formula("TCTB", "MOD")
```
