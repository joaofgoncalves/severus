# Calculate the Normalized Burn Ratio 2 (NBR2) for an image

This function calculates the Normalized Burn Ratio 2 (NBR2) for an image
in Google Earth Engine (GEE).

## Usage

``` r
sev_calc_nbr2(img)
```

## Arguments

- img:

  The input image for which to calculate the NBR2.

## Value

An image representing the calculated NBR2 with appropriate metadata.

## Details

The Normalized Burn Ratio 2 (NBR2) is a spectral index commonly used in
remote sensing to assess burned areas and monitor post-fire effects. It
is calculated using the formula: (SWIR1 - SWIR2) / (SWIR1 + SWIR2),
where SWIR1 and SWIR2 represent the respective short-wave infrared band
values of the input image. The NBR2 can help identify and quantify the
severity and extent of burn scars, vegetation recovery, and changes in
land cover after a fire event.

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'image' is a valid GEE image object
nbr2_image <- sev_calc_nbr2(image)
} # }
```
