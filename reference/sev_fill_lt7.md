# Interpolates missing values in Landsat 7 imagery

This function applies a focal mean filter to the Landsat 7 imagery in
order to interpolate missing values due to SLC-off issues. It calculates
the average of neighboring pixels within a square kernel of size 8x8 and
replaces the missing alues with the interpolated values.

## Usage

``` r
sev_fill_lt7(img)
```

## Arguments

- img:

  An Earth Engine image object representing Landsat 7 imagery.

## Value

An Earth Engine image object with missing values interpolated using a
focal mean filter.

## Details

The function uses the `focal_mean` function to calculate the average of
neighboring pixels within a square kernel of size 8x8. This kernel is
applied to the input image, and the resulting values are used to replace
the missing values in the image. The interpolation helps fill in the
gaps caused by missing or corrupted data in the Landsat 7 imagery caused
by SLC-off.
