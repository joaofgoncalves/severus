# Replace the Coordinate Reference System (CRS Code) in a String

This function replaces a specific CRS (Coordinate Reference System) code
in a given string with a new CRS code.

## Usage

``` r
sev_replace_crs_code(x, from, to)
```

## Arguments

- x:

  A character string in which the CRS code will be replaced.

- from:

  A character string representing the CRS code to be replaced.

- to:

  A character string representing the new CRS code to replace the
  original CRS code.

## Value

A character string with the replaced CRS code.

## Examples

``` r
sev_replace_crs_code("product_32755_v03.tif", from = "32755", to = "4326")
#> [1] "product_4326_v03.tif"
```
