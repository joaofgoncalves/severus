# Calculate the Modified Soil-Adjusted Vegetation Index (MSAVI) by Rogan and Yool (2001) for an image.

This function calculates the Modified Soil-Adjusted Vegetation Index
(MSAVI) by Rogan and Yool (2001) for an image in Google Earth Engine
(GEE).

## Usage

``` r
sev_calc_msavi(img)
```

## Arguments

- img:

  The input image for which to calculate the MSAVI.

## Value

An image representing the calculated MSAVI with appropriate metadata.

## Details

The Modified Soil-Adjusted Vegetation Index (MSAVI) by Rogan and Yool
(2001) is a modification of the Soil-Adjusted Vegetation Index (SAVI)
that improves the index's performance in areas with low vegetation
cover.

It is calculated using the formula:

(2NIR + 1 - sqrt(pow((2NIR + 1), 2) - 8 \* (NIR - RED))) / 2,

where NIR and RED represent the respective near-infrared and red band
values of the input image. The MSAVI is particularly useful for
estimating vegetation greenness in sparse vegetation areas.

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'image' is a valid GEE image object
msavi_image <- sev_calc_msavi(image)
} # }
```
