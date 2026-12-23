# Calculate the Normalized Difference Water Index (NDWI) for an image.

This function calculates the Normalized Difference Water Index (NDWI)
for an image in Google Earth Engine (GEE).

## Usage

``` r
sev_calc_ndwi(img)
```

## Arguments

- img:

  The input image for which to calculate the NDWI.

## Value

An image representing the calculated NDWI with appropriate metadata.

## Details

The Normalized Difference Water Index (NDWI) is a derived index used to
estimate the leaf water content at the canopy level. It is particularly
useful for mapping water bodies and assessing vegetation water stress.
The NDWI is calculated using the formula:

(NIR - SWIR1) / (NIR + SWIR1)

where NIR and SWIR1 represent the respective near-infrared and shortwave
infrared band values of the input image. Higher NDWI values indicate the
presence of more water content, while lower values indicate less water
content.

## References

Gao, B. 1996. "NDWI - A normalized difference water index for remote
sensing of vegetation liquid water from space." Remote Sensing of
Environment, 58(3), 257-266.
[doi:10.1016/S0034-4257(96)00067-3](https://doi.org/10.1016/S0034-4257%2896%2900067-3)

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'image' is a valid GEE image object
ndwi_image <- sev_calc_ndwi(image)
} # }
```
