# Masks clouds in MOD13Q1 vegetation index imagery

This function applies a cloud mask to MOD13Q1 vegetation index imagery
based on the SummaryQA band values.

## Usage

``` r
sev_mask_clouds_mod13q1(image)
```

## Arguments

- image:

  An ee\$Image object representing the MOD13Q1 vegetation index imagery.

## Value

An ee\$Image object with clouds masked out.

## Details

The function applies a mask to the input image using the SummaryQA band
values. It extracts specific bits from the SummaryQA band using the
`sev_bitwise_extract` function and creates a mask based on the extracted
values. Cloudy pixels are masked out by setting them to `NA` (Not
Available) in the output image.
