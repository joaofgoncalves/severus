# Adapted NBR+ (Normalized Burn Ratio Plus) that are not Sentinel-2

Calculates the NBR+ (Normalized Burn Ratio Plus) from an input image
using the SWIR2, NIR, Green, and Blue bands. This function modifies the
calculation to use the NIR band instead of the Red edge-4 band used in
the original index formulation.

## Usage

``` r
sev_calc_nbrp(img)
```

## Arguments

- img:

  An input image containing SWIR2, NIR, Green, and Blue bands.

## Value

An image representing the NBR+.

## Details

This function calculates the NBR+ (Normalized Burn Ratio Plus) using the
SWIR2, NIR, Green, and Blue bands. The formula for NBR+ is: -1 \*
((SWIR2 - NIR - Green - Blue) / (SWIR2 + NIR + Green + Blue)).

The input image should contain the SWIR2, NIR, Green, and Blue bands as
specified in the function. The output image will have a band named
'NBRP' and will inherit the properties of the input image.

Please note that the NBR+ index was adjusted to a negative form to give
positive deltas high severity. The adjustment was made according to the
paper by Alcaras (2022).

## References

Alcaras, E., Costantino, D., Guastaferro, F., Parente, C., Pepe, M.
2022. "Normalized Burn Ratio Plus (NBR+): A New Index for Sentinel-2
Imagery." Remote Sensing, 14(7), 1727.
[doi:10.3390/rs14071727](https://doi.org/10.3390/rs14071727)

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with SWIR2, NIR, Green, and Blue bands
img <- ee$Image('path/to/image')

# Calculate NBR+
nbrp <- sev_calc_nbrp(img)
} # }
```
