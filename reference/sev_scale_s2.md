# Scales Sentinel-2 imagery data

This function scales the pixel values of Sentinel-2 imagery by
multiplying them with a scaling factor of 0.0001. It is commonly used to
convert the data from integer format to floating-point format.

## Usage

``` r
sev_scale_s2(img)
```

## Arguments

- img:

  An Earth Engine image object representing Sentinel-2 imagery.

## Value

An Earth Engine image object with scaled pixel values.

## Details

The function performs the following step:

1.  Multiplies the pixel values of the input image by a scaling factor
    of 0.0001 using the `multiply` function.
