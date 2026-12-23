# Spectral Index Full Name

This function retrieves the full name of a spectral index based on its
acronym.

## Usage

``` r
sev_index_name(spiAcronym, config = sev_config_get())
```

## Arguments

- spiAcronym:

  The acronym of the spectral index.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md),
  with your own indices.

## Value

Character. The full name of the spectral index corresponding to the
given acronym.

## Examples

``` r
fullname <- sev_index_name("NBR")
```
