# Calculate NBR+ (Normalized Burn Ratio Plus) for Sentinel-2

Calculates the NBR+ (Normalized Burn Ratio Plus) for Sentinel-2 images
using the SWIR2, RE4, Green, and Blue bands.

## Usage

``` r
sev_calc_nbrp_s2(img)
```

## Arguments

- img:

  An input image containing SWIR2, RE4, Green, and Blue bands.

## Value

An image representing the NBR+ for Sentinel-2.

## Details

This function calculates the NBR+ (Normalized Burn Ratio Plus) for
Sentinel-2 images using the SWIR2, RE4, Green, and Blue bands. The
formula for NBR+ is: -1 \* ((SWIR2 - RE4 - Green - Blue) / (SWIR2 +
RE4 + Green + Blue)).

The input image should contain the SWIR2, RE4, Green, and Blue bands as
specified in the function. The output image will have a band named
'NBRP' and will inherit the properties of the input image.

Note: Please note that the NBR+ index was adjusted to a negative form to
give positive deltas high severity. The adjustment was made according to
the specified note.

## References

Alcaras, E., Costantino, D., Guastaferro, F., Parente, C., Pepe, M.
2022. "Normalized Burn Ratio Plus (NBR+): A New Index for Sentinel-2
Imagery." Remote Sensing, 14(7), 1727.
[doi:10.3390/rs14071727](https://doi.org/10.3390/rs14071727)

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with SWIR2, RE4, Green, and Blue bands
img <- ee$Image('path/to/image')

# Calculate NBR+ for Sentinel-2
nbrp <- sev_calc_nbrp_s2(img)
} # }
```
