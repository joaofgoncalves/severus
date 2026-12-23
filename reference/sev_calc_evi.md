# Calculate Enhanced Vegetation Index (EVI)

Calculates the EVI from an input image using the NIR (Near Infrared),
Red, and Blue bands.

## Usage

``` r
sev_calc_evi(img)
```

## Arguments

- img:

  An input image containing NIR, Red, and Blue bands.

## Value

An image representing the EVI.

## Details

This function calculates the Enhanced Vegetation Index (EVI) using the
NIR, Red, and Blue bands. The formula for EVI is: 2.5 ((NIR - Red) /
(NIR + 6 Red - 7.5 Blue + 1)).

The input image should contain the NIR, Red, and Blue bands as specified
in the function. The output image will have a band named 'EVI' and will
inherit the properties of the input image.

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with NIR, Red, and Blue bands
img <- ee$Image('path/to/image')

# Calculate EVI
evi <- sev_calc_evi(img)
} # }
```
