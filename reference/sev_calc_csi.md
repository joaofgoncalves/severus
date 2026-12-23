# Calculate Char Soil Index (CSI)

Calculates the Char Soil Index (CSI) from an input image using the NIR
and SWIR2 bands.

## Usage

``` r
sev_calc_csi(img)
```

## Arguments

- img:

  An input image containing NIR and SWIR2 bands.

## Value

An image representing the CSI.

## Details

This function calculates the Char Soil Index (CSI) using the NIR and
SWIR2 bands. The formula for CSI is: NIR / SWIR2.

The input image should contain the NIR and SWIR2 bands as specified in
the function. The output image will have a band named 'CSI' and will
inherit the properties of the input image.

Based on Smith et al. (2007).

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with NIR and SWIR2 bands
img <- ee$Image('path/to/image')

# Calculate CSI
csi <- sev_calc_csi(img)
} # }
```
