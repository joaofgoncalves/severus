# Calculate Normalized Burn Ratio (NBR)

Calculates the NBR from an input image using the NIR (Near Infrared) and
SWIR2 (Shortwave Infrared 2) bands.

## Usage

``` r
sev_calc_nbr(img)
```

## Arguments

- img:

  An input image containing NIR and SWIR2 bands.

## Value

An image representing the NBR.

## Details

This function calculates the NBR (Normalized Burn Ratio) by taking the
difference between the NIR and SWIR2 bands and normalizing it. The NBR
is commonly used to assess burned area severity and vegetation recovery
after wildfires.

The input image should contain the NIR and SWIR2 bands as specified in
the function. The output image will have a band named 'NBR' and will
inherit the properties of the input image.

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with NIR and SWIR2 bands
img <- ee$Image('path/to/image')

# Calculate NBR
nbr <- sev_calc_nbr(img)
} # }
```
