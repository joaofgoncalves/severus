# Scales Landsat top-of-atmosphere (TOA) imagery (placeholder function)

This function maintains the top-of-atmosphere (TOA) reflectance
(placeholder function because values area already scaled in this case)

## Usage

``` r
sev_scale_lt_toa(img)
```

## Arguments

- img:

  An Earth Engine image object representing Landsat top-of-atmosphere
  (TOA) imagery.

## Value

An Earth Engine image object with the TOA reflectance values

## Details

The function simply multiplies the input image by a scaling factor of 1
using the `multiply` function. This operation retains the original TOA
values of the image.
