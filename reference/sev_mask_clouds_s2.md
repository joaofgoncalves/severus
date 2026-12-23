# Masks clouds and cirrus from Sentinel-2 imagery

This function applies a cloud and cirrus mask to Sentinel-2 imagery
based on the quality assessment (QA) layer. It identifies cloud and
cirrus pixels using specific bit masks and creates a mask to remove
those pixels from the image.

## Usage

``` r
sev_mask_clouds_s2(img, snow = FALSE)
```

## Arguments

- img:

  An Earth Engine image object representing Sentinel-2 imagery.

- snow:

  Also mask snow? Needs the scene classification of level 2 images.

## Value

An Earth Engine image object with clouds and cirrus masked.

## Details

The function performs the following steps:

1.  Selects the quality assessment (QA) layer from the input image.

2.  Defines bit masks for cloud and cirrus (bits 10 and 11).

3.  Creates a mask by checking that both cloud and cirrus flags are set
    to zero, indicating clear conditions.

4.  Applies the mask to the input image using the `updateMask` function.
