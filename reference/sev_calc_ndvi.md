# Calculate Normalized Difference Vegetation Index (NDVI)

Calculates the NDVI from an input image using the NIR (Near Infrared)
and Red bands.

## Usage

``` r
sev_calc_ndvi(img)
```

## Arguments

- img:

  An input image containing NIR and Red bands.

## Value

An image representing the NDVI.

## Details

This function calculates the NDVI (Normalized Difference Vegetation
Index) by taking the difference between the NIR and Red bands and
normalizing it. The NDVI is a common index used to assess vegetation
health and density.

The input image should contain the NIR and Red bands as specified in the
function. The output image will have a band named 'NDVI' and will
inherit the properties of the input image.

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with NIR and Red bands
img <- ee$Image('path/to/image')

# Calculate NDVI
ndvi <- sev_calc_ndvi(img)
} # }
```
