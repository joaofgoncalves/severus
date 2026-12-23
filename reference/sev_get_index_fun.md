# Gets a Spectral Index Function based on the index name and satellite

This function selects and returns the corresponding spectral index
calculation function based on the specified parameters.

## Usage

``` r
sev_get_index_fun(
  baseIndex,
  satCode = NULL,
  modisProduct = NULL,
  config = sev_config_get()
)
```

## Arguments

- baseIndex:

  The spectral index to be calculated (character).

- satCode:

  The satellite code (character). Default is NULL.

- modisProduct:

  The MODIS product (character). Default is NULL.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md),
  with your own indices.

## Value

The spectral index calculation function.
