# Calculate the Burned Area Index (BAI) for an image.

This function calculates the Burned Area Index (BAI) for an image in
Google Earth Engine (GEE).

## Usage

``` r
sev_calc_bai(img)
```

## Arguments

- img:

  The input image for which to calculate the BAI.

## Value

An image representing the calculated BAI with appropriate metadata.

## Details

The Burned Area Index (BAI) is a spectral index used to detect burned
areas in remote sensing imagery. It is calculated using the formula: -1
/ ((0.1 - RED)^2 + (0.06 - NIR)^2), where RED represents the red band
values of the input image and NIR represents the near-infrared band
values. The BAI can be used to identify areas affected by fire and
assess the severity of burn scars.

NOTE: THIS INDEX WAS ADJUSTED TO NEGATIVE FORM TO GIVE POSITIVE DELTAS
HIGH SEVERITY

## Examples

``` r
if (FALSE) { # \dontrun{
# Assuming 'image' is a valid GEE image object
bai_image <- sev_calc_bai(image)
} # }
```
