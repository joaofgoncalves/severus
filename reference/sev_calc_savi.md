# Calculate the Soil-Adjusted Vegetation Index (SAVI) for an image.

This function calculates the Soil-Adjusted Vegetation Index (SAVI) for
an image in Google Earth Engine (GEE).

## Usage

``` r
sev_calc_savi(img)
```

## Arguments

- img:

  The input image for which to calculate the SAVI.

## Value

An image representing the calculated SAVI with appropriate metadata.

## Details

The Soil-Adjusted Vegetation Index (SAVI) is a vegetation index that
adjusts the standard NDVI (Normalized Difference Vegetation Index) by
taking into account the soil background reflectance. It is calculated
using the formula: (1 + L) \* (NIR - RED) / (NIR + RED + L),

where NIR and RED represent the respective near-infrared and red band
values of the input image, and L is a soil adjustment factor (typically
set to 0.5).

The SAVI is useful for vegetation analysis in areas with varying soil
backgrounds and can help minimize the influence of soil reflectance.

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'image' is a valid GEE image object
savi_image <- sev_calc_savi(image)
} # }
```
