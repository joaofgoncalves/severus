# Scales the values of MODIS images

This function scales the pixel values of an image in MOD format by
multiplying them with a scaling factor of 0.0001.

## Usage

``` r
sev_scale_mod(img)
```

## Arguments

- img:

  An `ee$Image` object representing the MOD-format image.

## Value

An `ee$Image` object with scaled pixel values.

## Details

The function applies a scaling factor of 0.0001 to the pixel values of
the input image. This scaling is commonly used to convert MOD-format
pixel values to their physical measurement units.
