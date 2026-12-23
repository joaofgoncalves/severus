# Calculate TCTB (Tasseled Cap Transformation Brightness) for Landsat-5

Calculates the TCTB (Tasseled Cap Transformation Brightness) for
Landsat-5 images using the Blue, Green, Red, NIR, SWIR1, and SWIR2
bands.

## Usage

``` r
sev_calc_tctb_l5(img)
```

## Arguments

- img:

  An input image containing the Blue, Green, Red, NIR, SWIR1, and SWIR2
  bands.

## Value

An image containing the TCTB values.

## Details

The TCTB is calculated using the formula described in the references.
