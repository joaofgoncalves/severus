# Get a specific Scale Function based on the satellite code and processing level

This function selects and returns the corresponding scaling function
based on the specified parameters.

## Usage

``` r
sev_get_scale_fun(satCode, procLevel = NULL, modisProduct = NULL)
```

## Arguments

- satCode:

  The satellite code (character).

- procLevel:

  The processing level (character). Default is NULL.

- modisProduct:

  The MODIS product (character). Default is NULL.

## Value

The scaling function.
