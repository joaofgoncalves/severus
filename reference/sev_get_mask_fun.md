# Get a specific Cloud Mask Function by satellite name

This function selects and returns the corresponding cloud mask function
based on the specified parameters.

## Usage

``` r
sev_get_mask_fun(satCode, modisProduct = NULL, config = sev_config_get())
```

## Arguments

- satCode:

  The satellite code (character).

- modisProduct:

  The MODIS product (character). Default is NULL.

- config:

  Settings created with
  [`sev_config()`](https://joaofgoncalves.github.io/severus/reference/sev_config.md),
  with the options of the masks.

## Value

The cloud mask function.
