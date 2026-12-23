# Gets a Spectral Index Function based on the index name and satellite

This function selects and returns the corresponding spectral index
calculation function based on the specified parameters.

## Usage

``` r
sev_get_index_fun(baseIndex, satCode = NULL, modisProduct = NULL)
```

## Arguments

- baseIndex:

  The spectral index to be calculated (character).

- satCode:

  The satellite code (character). Default is NULL.

- modisProduct:

  The MODIS product (character). Default is NULL.

## Value

The spectral index calculation function.
