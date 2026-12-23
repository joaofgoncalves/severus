# Masks clouds, cloud shadows, and cirrus in MOD09A1 imagery

This function applies cloud, cloud shadow, and cirrus masks to MOD09A1
imagery based on the StateQA band values. It extracts specific bits from
the StateQA band using the `sev_bitwise_extract` function and applies
masks based on the extracted values.

## Usage

``` r
sev_mask_clouds_mod09a1(image, snow = FALSE)
```

## Arguments

- image:

  An ee\$Image object representing the MOD09A1 imagery.

- snow:

  Also mask snow?

## Value

An ee\$Image object with clouds, cloud shadows, and cirrus masked out.

## Details

The function applies masks to the input image using the StateQA band
values. It extracts specific bits from the StateQA band using the
`sev_bitwise_extract` function and creates masks based on the extracted
values. Clouds, cloud shadows, and cirrus are masked out by setting the
corresponding pixels to `NA` (Not Available) in the output image.
