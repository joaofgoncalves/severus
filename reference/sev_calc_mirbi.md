# Calculate Mid-Infrared Burn Index (MIRBI)

Calculates the Mid-Infrared Burn Index (MIRBI) from an input image using
the SWIR1 and SWIR2 bands.

## Usage

``` r
sev_calc_mirbi(img)
```

## Arguments

- img:

  An input image containing SWIR1 and SWIR2 bands.

## Value

An image representing the MIRBI.

## Details

This function calculates the Mid-Infrared Burn Index (MIRBI) using the
SWIR1 and SWIR2 bands. The formula for MIRBI is: -1 \* (10 \* SWIR2 -
9.8 \* SWIR1 + 2).

The input image should contain the SWIR1 and SWIR2 bands as specified in
the function. The output image will have a band named 'MIRBI' and will
inherit the properties of the input image.

Trigg, S., & Flasse, S. (2001). An evaluation of different bi-spectral
spaces for discriminating burned shrub-savannah. International Journal
of RemoteSensing, 22(13), 2641-2647.
https://doi.org/10.1080/01431160110053185

NOTE: THIS INDEX WAS ADJUSTED TO NEGATIVE FORM TO GIVE POSITIVE DELTAS
HIGH SEVERITY

## Examples

``` r
if (FALSE) { # \dontrun{
# Load an image with SWIR1 and SWIR2 bands
img <- ee$Image('path/to/image')

# Calculate MIRBI
mirbi <- sev_calc_mirbi(img)
} # }
```
