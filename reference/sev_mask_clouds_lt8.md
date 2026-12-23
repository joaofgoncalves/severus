# Masks clouds in Landsat 8 imagery

This function applies a cloud mask to Landsat 8 imagery based on the
quality assessment (QA) layer. Clouds, cloud shadows, and cirrus clouds
are identified using specific bit masks and are then masked out in the
image.

## Usage

``` r
sev_mask_clouds_lt8(img, dilated = TRUE, snow = FALSE)
```

## Arguments

- img:

  An Earth Engine image object representing Landsat 8 imagery.

- dilated:

  Also mask the pixels next to clouds?

- snow:

  Also mask snow?

## Value

An Earth Engine image object with clouds, cloud shadows, and cirrus
clouds masked out.

## Details

The function performs the following steps:

1.  Selects the quality assessment (QA) layer from the input image using
    the `select` function.

2.  Defines the bit masks for cirrus clouds, clouds, and cloud shadows
    using the `ee$Number` function and bitwise left shift operator
    (`%<<%`).

3.  Applies the masks for cirrus clouds, clouds, and cloud shadows by
    performing bitwise operations (`bitwiseAnd`) on the QA layer and
    checking if the corresponding bits are set to zero.

4.  Updates the image mask using the `updateMask` function, where pixels
    identified as cirrus clouds, clouds, or cloud shadows are masked
    out.
